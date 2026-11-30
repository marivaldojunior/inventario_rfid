import 'dart:math';

/// Estado do envio de uma conferência concluída.
///
/// ```text
/// pendente ──iniciarEnvio──▶ enviando ──aceito──────────▶ enviado
///    ▲                          │
///    └──falhaTemporaria─────────┤ (com backoff, até o limite)
///                               └──falhaPermanente / limite──▶ falhou
/// falhou ──reenviarAgora (botão "sincronizar agora")──▶ pendente
/// ```
enum EstadoDoEnvio { pendente, enviando, enviado, falhou }

/// Quanto esperar entre as tentativas de envio.
///
/// Decisão: backoff exponencial com **full jitter**. O atraso é um valor
/// aleatório entre 0 e `min(atrasoMaximo, atrasoInicial * 2^(n-1))`.
///
/// - Sem backoff, um servidor fora do ar recebe tentativas sem parar, e a
///   bateria do coletor acaba.
/// - Sem jitter, todos os coletores que voltam à rede ao mesmo tempo (o
///   Wi-Fi do almoxarifado volta) tentam juntos, de novo e de novo, nos
///   mesmos instantes.
///
/// Fonte: Marc Brooker, "Exponential Backoff And Jitter", AWS Architecture
/// Blog (2015). O texto compara as variantes. O full jitter faz menos
/// chamadas no total, e o trade-off é um atraso às vezes perto de zero.
final class PoliticaDeReenvio {
  const PoliticaDeReenvio({
    this.atrasoInicial = const Duration(seconds: 5),
    this.atrasoMaximo = const Duration(minutes: 15),
    this.limiteDeTentativas = 8,
  }) : assert(limiteDeTentativas >= 1);

  final Duration atrasoInicial;
  final Duration atrasoMaximo;

  /// Depois deste número de tentativas com falha, o item vai para
  /// [EstadoDoEnvio.falhou] e só sai de lá pelo botão "sincronizar agora".
  /// Sem limite, um envio que nunca passa (um bug no formato, por exemplo)
  /// tentaria para sempre.
  final int limiteDeTentativas;

  /// O maior atraso possível depois de [tentativasFeitas] falhas.
  Duration teto(int tentativasFeitas) {
    // Dobra com um laço, e não com `1 << n`: no JavaScript (painel web), os
    // operadores de bits usam só 32 bits, e o `_core` compila para a web.
    var micros = atrasoInicial.inMicroseconds;
    for (var i = 1; i < tentativasFeitas; i++) {
      micros *= 2;
      if (micros >= atrasoMaximo.inMicroseconds) return atrasoMaximo;
    }
    return Duration(microseconds: min(micros, atrasoMaximo.inMicroseconds));
  }

  /// O atraso sorteado (full jitter) depois de [tentativasFeitas] falhas.
  Duration atraso(int tentativasFeitas, Random random) {
    final tetoEmMs = teto(tentativasFeitas).inMilliseconds;
    return Duration(milliseconds: random.nextInt(tetoEmMs + 1));
  }
}

/// Um item da fila de envio: a conferência, a chave de idempotência e o
/// estado das tentativas.
///
/// O item é imutável. Cada transição devolve um item novo, e o repositório
/// salva o item novo. As transições são regras puras, sem relógio e sem
/// acesso ao banco, e por isso têm testes simples.
final class ItemDaFila {
  const ItemDaFila({
    required this.conferenciaId,
    required this.chaveDeIdempotencia,
    required this.estado,
    required this.tentativas,
    required this.proximaTentativaEm,
    required this.criadoEm,
    this.ultimoErro,
  });

  /// Um item novo, pronto para enviar agora.
  ///
  /// A [chaveDeIdempotencia] é um UUID gerado no aparelho (`gerarUuidV4`) e
  /// não muda nas tentativas. O servidor guarda as chaves que já recebeu. Um
  /// envio repetido (a resposta se perdeu, e o app tentou de novo) volta como
  /// "duplicado", e o servidor não cria uma segunda conferência. Sem a chave,
  /// uma rede ruim cria conferências em dobro.
  factory ItemDaFila.novo({
    required String conferenciaId,
    required String chaveDeIdempotencia,
    required DateTime agora,
  }) => ItemDaFila(
    conferenciaId: conferenciaId,
    chaveDeIdempotencia: chaveDeIdempotencia,
    estado: EstadoDoEnvio.pendente,
    tentativas: 0,
    proximaTentativaEm: agora,
    criadoEm: agora,
  );

  final String conferenciaId;
  final String chaveDeIdempotencia;
  final EstadoDoEnvio estado;

  /// Tentativas já começadas (com sucesso ou não).
  final int tentativas;

  /// Antes desta hora, o item espera (backoff). Só vale no estado pendente.
  final DateTime proximaTentativaEm;

  final DateTime criadoEm;

  /// Motivo da última falha, para a tela de detalhe.
  final String? ultimoErro;

  /// O item pode ser enviado em [agora].
  bool prontoParaEnviar(DateTime agora) =>
      estado == EstadoDoEnvio.pendente && !proximaTentativaEm.isAfter(agora);

  /// pendente → enviando. Conta a tentativa já no início: se o app morrer no
  /// meio do envio, a tentativa conta para o limite.
  ItemDaFila iniciarEnvio() {
    _exigir(EstadoDoEnvio.pendente, 'iniciarEnvio');
    return _copia(estado: EstadoDoEnvio.enviando, tentativas: tentativas + 1);
  }

  /// enviando → enviado. Uma resposta "duplicado" também chega aqui: para o
  /// app, o servidor já tem a conferência.
  ItemDaFila aceito() {
    _exigir(EstadoDoEnvio.enviando, 'aceito');
    return _copia(estado: EstadoDoEnvio.enviado, ultimoErro: null);
  }

  /// enviando → pendente com backoff, ou → falhou quando acabam as tentativas.
  ItemDaFila falhaTemporaria({
    required String erro,
    required DateTime agora,
    required PoliticaDeReenvio politica,
    required Random random,
  }) {
    _exigir(EstadoDoEnvio.enviando, 'falhaTemporaria');
    if (tentativas >= politica.limiteDeTentativas) {
      return _copia(estado: EstadoDoEnvio.falhou, ultimoErro: erro);
    }
    return _copia(
      estado: EstadoDoEnvio.pendente,
      proximaTentativaEm: agora.add(politica.atraso(tentativas, random)),
      ultimoErro: erro,
    );
  }

  /// enviando → falhou, sem novas tentativas automáticas. Para um erro que
  /// não melhora com o tempo (o servidor recusou o formato, por exemplo).
  ItemDaFila falhaPermanente(String erro) {
    _exigir(EstadoDoEnvio.enviando, 'falhaPermanente');
    return _copia(estado: EstadoDoEnvio.falhou, ultimoErro: erro);
  }

  /// enviando → pendente, para enviar agora. Para um envio que o app não viu
  /// terminar (o processo morreu, ou o Android matou o app no meio).
  ///
  /// Reenviar é seguro por causa da chave de idempotência: se o servidor já
  /// recebeu, ele responde "duplicado".
  ItemDaFila envioInterrompido(DateTime agora) {
    _exigir(EstadoDoEnvio.enviando, 'envioInterrompido');
    return _copia(
      estado: EstadoDoEnvio.pendente,
      proximaTentativaEm: agora,
      ultimoErro: 'Envio interrompido',
    );
  }

  /// O botão "sincronizar agora": ignora a espera do backoff e tira o item de
  /// [EstadoDoEnvio.falhou] com as tentativas zeradas. Os itens enviando e
  /// enviado não mudam.
  ///
  /// A chave de idempotência continua a mesma: o conteúdo é o mesmo.
  ItemDaFila reenviarAgora(DateTime agora) => switch (estado) {
    EstadoDoEnvio.pendente => _copia(proximaTentativaEm: agora),
    EstadoDoEnvio.falhou => _copia(
      estado: EstadoDoEnvio.pendente,
      tentativas: 0,
      proximaTentativaEm: agora,
    ),
    EstadoDoEnvio.enviando || EstadoDoEnvio.enviado => this,
  };

  void _exigir(EstadoDoEnvio esperado, String transicao) {
    if (estado != esperado) {
      throw StateError(
        '$transicao exige ${esperado.name}, e não ${estado.name}',
      );
    }
  }

  // `ultimoErro` usa um marcador para aceitar `null` como valor novo.
  static const _manter = Object();

  ItemDaFila _copia({
    EstadoDoEnvio? estado,
    int? tentativas,
    DateTime? proximaTentativaEm,
    Object? ultimoErro = _manter,
  }) => ItemDaFila(
    conferenciaId: conferenciaId,
    chaveDeIdempotencia: chaveDeIdempotencia,
    estado: estado ?? this.estado,
    tentativas: tentativas ?? this.tentativas,
    proximaTentativaEm: proximaTentativaEm ?? this.proximaTentativaEm,
    criadoEm: criadoEm,
    ultimoErro: identical(ultimoErro, _manter)
        ? this.ultimoErro
        : ultimoErro as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is ItemDaFila &&
      other.conferenciaId == conferenciaId &&
      other.chaveDeIdempotencia == chaveDeIdempotencia &&
      other.estado == estado &&
      other.tentativas == tentativas &&
      other.proximaTentativaEm == proximaTentativaEm &&
      other.criadoEm == criadoEm &&
      other.ultimoErro == ultimoErro;

  @override
  int get hashCode => Object.hash(
    conferenciaId,
    chaveDeIdempotencia,
    estado,
    tentativas,
    proximaTentativaEm,
    criadoEm,
    ultimoErro,
  );

  @override
  String toString() =>
      'ItemDaFila($conferenciaId, ${estado.name}, tentativas: $tentativas)';
}
