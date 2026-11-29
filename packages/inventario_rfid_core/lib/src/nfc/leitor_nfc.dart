import 'dart:async';

import '../resultado.dart';
import 'texto_ndef.dart';

/// Estado do NFC no aparelho.
enum EstadoNfc { indisponivel, desligado, ligado }

/// Uma tag NFC lida, com os dados crus que o Kotlin entrega.
final class TagNfcLida {
  const TagNfcLida({
    required this.uid,
    required this.dataHora,
    this.payloadTexto,
    this.tecnologias = const [],
  });

  /// Identificador da tag (4, 7 ou 10 bytes). O fabricante grava o UID e ele
  /// não muda. Atenção: algumas tags e celulares geram um UID aleatório a
  /// cada leitura, por isso o app identifica a sala pelo texto, não pelo UID.
  final List<int> uid;

  final DateTime dataHora;

  /// Payload cru do primeiro registro NDEF Text, ou `null` quando a tag não
  /// tem esse registro. Use `identificarSala` para interpretar.
  final List<int>? payloadTexto;

  /// Tecnologias que a tag aceita, por exemplo `NfcA`, `MifareUltralight` e
  /// `Ndef`. Ajudam a explicar por que uma tag não aceita gravação.
  final List<String> tecnologias;

  String get uidHex => uidEmHex(uid);
}

/// UID no formato `04:A1:B2:C3`.
String uidEmHex(List<int> uid) =>
    uid.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');

/// Por que a gravação da tag falhou.
enum FalhaGravacao {
  nfcIndisponivel,
  nfcDesligado,

  /// A tag não tem NDEF nem pode ser formatada para NDEF (por exemplo, uma
  /// MIFARE Classic num celular sem suporte).
  tagIncompativel,

  /// A tag foi bloqueada para gravação.
  somenteLeitura,

  /// A mensagem NDEF não cabe na memória da tag.
  semEspaco,

  /// A tag saiu do campo do NFC antes do fim da gravação.
  tagPerdida,

  /// Outro erro de entrada e saída com a tag.
  falhaDeComunicacao,

  /// O app cancelou a gravação antes de uma tag chegar.
  cancelada,
}

/// NFC do aparelho: estado, leitura de tags e gravação de texto NDEF.
///
/// O app depende desta interface, não do plugin. Assim os testes usam o
/// [LeitorNfcFake] e rodam sem aparelho.
abstract interface class LeitorNfc {
  Future<EstadoNfc> estado();

  /// Tags lidas enquanto a leitura está ligada.
  Stream<TagNfcLida> get tags;

  /// Liga a leitura. Ligue só na tela que espera uma tag: com a leitura
  /// ligada, o Android não entrega a tag para outros apps.
  Future<void> iniciarLeitura();

  Future<void> pararLeitura();

  /// Grava um registro NDEF Text com o [texto] na **próxima** tag aproximada
  /// e devolve o UID da tag gravada.
  ///
  /// Uma gravação pendente tem prioridade sobre a leitura: a tag aproximada
  /// é gravada e não aparece em [tags]. Um novo pedido cancela o pedido
  /// anterior.
  Future<Resultado<List<int>, FalhaGravacao>> gravarTexto(String texto);

  /// Cancela a gravação pendente. Ela termina com [FalhaGravacao.cancelada].
  Future<void> cancelarGravacao();
}

/// Implementação em memória para testes.
///
/// Use [aproximar] para simular uma tag no campo do NFC.
final class LeitorNfcFake implements LeitorNfc {
  LeitorNfcFake([this.atual = EstadoNfc.ligado]);

  EstadoNfc atual;

  /// Falha que a próxima gravação devolve. `null` = a gravação dá certo.
  FalhaGravacao? proximaFalhaDeGravacao;

  /// Textos gravados com sucesso, na ordem.
  final textosGravados = <String>[];

  final _tags = StreamController<TagNfcLida>.broadcast();
  var _lendo = false;
  Completer<Resultado<List<int>, FalhaGravacao>>? _gravacao;
  String? _textoPendente;

  bool get lendo => _lendo;

  bool get aguardandoTagParaGravar => _gravacao != null;

  @override
  Future<EstadoNfc> estado() async => atual;

  @override
  Stream<TagNfcLida> get tags => _tags.stream;

  @override
  Future<void> iniciarLeitura() async => _lendo = true;

  @override
  Future<void> pararLeitura() async => _lendo = false;

  @override
  Future<Resultado<List<int>, FalhaGravacao>> gravarTexto(String texto) {
    _concluir(const Falha(FalhaGravacao.cancelada));
    switch (atual) {
      case EstadoNfc.indisponivel:
        return Future.value(const Falha(FalhaGravacao.nfcIndisponivel));
      case EstadoNfc.desligado:
        return Future.value(const Falha(FalhaGravacao.nfcDesligado));
      case EstadoNfc.ligado:
        final gravacao = Completer<Resultado<List<int>, FalhaGravacao>>();
        _gravacao = gravacao;
        _textoPendente = texto;
        return gravacao.future;
    }
  }

  @override
  Future<void> cancelarGravacao() async =>
      _concluir(const Falha(FalhaGravacao.cancelada));

  /// Simula uma tag no campo do NFC. Como no Kotlin, a gravação pendente vem
  /// antes da leitura.
  void aproximar(TagNfcLida tag) {
    if (_gravacao != null) {
      final falha = proximaFalhaDeGravacao;
      proximaFalhaDeGravacao = null;
      if (falha == null) textosGravados.add(_textoPendente!);
      _concluir(falha == null ? Sucesso(tag.uid) : Falha(falha));
    } else if (_lendo && !_tags.isClosed) {
      _tags.add(tag);
    }
  }

  /// Tag de teste com o [texto] num registro NDEF Text (ou sem registro,
  /// quando [texto] é `null`).
  static TagNfcLida tagComTexto(
    String? texto, {
    List<int> uid = const [0x04, 0xA1, 0xB2, 0xC3, 0xD4, 0xE5, 0xF6],
  }) => TagNfcLida(
    uid: uid,
    dataHora: DateTime(2026, 11, 29),
    payloadTexto: texto == null ? null : codificarTextoNdef(texto),
    tecnologias: const ['NfcA', 'MifareUltralight', 'Ndef'],
  );

  Future<void> fechar() async {
    _concluir(const Falha(FalhaGravacao.cancelada));
    await _tags.close();
  }

  void _concluir(Resultado<List<int>, FalhaGravacao> resultado) {
    final gravacao = _gravacao;
    _gravacao = null;
    _textoPendente = null;
    gravacao?.complete(resultado);
  }
}
