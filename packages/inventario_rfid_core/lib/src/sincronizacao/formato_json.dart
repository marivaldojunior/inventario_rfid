import 'dart:convert';

import '../conferencia/registro_de_conferencia.dart';
import '../leitura/leitor_de_tags.dart';
import '../resultado.dart';

/// Versão atual do formato JSON da conferência.
///
/// O app mobile escreve e o painel web (Fase 5) lê este formato. Os 2 podem
/// estar em versões diferentes: um aparelho sem atualização envia o formato
/// antigo por meses. Por isso, o JSON leva o número da versão no campo
/// `formato`, e as regras de mudança são:
///
/// - Um campo novo e opcional **não** muda a versão. O leitor ignora os campos
///   que não conhece.
/// - Remover um campo, mudar o tipo ou o significado de um campo muda a
///   versão. O leitor recusa uma versão maior que [versaoDoFormato]
///   ([VersaoNaoSuportada]), em vez de ler dados errados.
const versaoDoFormato = 1;

/// Motivo da falha ao ler o JSON de uma conferência.
sealed class ErroDeFormato {
  const ErroDeFormato();
}

/// O JSON vem de uma versão do formato mais nova que este código.
final class VersaoNaoSuportada extends ErroDeFormato {
  const VersaoNaoSuportada(this.versao);

  final Object? versao;

  @override
  bool operator ==(Object other) =>
      other is VersaoNaoSuportada && other.versao == versao;

  @override
  int get hashCode => versao.hashCode;

  @override
  String toString() => 'VersaoNaoSuportada($versao)';
}

/// Um campo obrigatório falta ou tem o tipo errado.
final class CampoInvalido extends ErroDeFormato {
  const CampoInvalido(this.campo);

  final String campo;

  @override
  bool operator ==(Object other) =>
      other is CampoInvalido && other.campo == campo;

  @override
  int get hashCode => campo.hashCode;

  @override
  String toString() => 'CampoInvalido($campo)';
}

// Nomes fixos no JSON, e não `enum.name`: renomear um valor do enum no Dart
// não pode mudar o formato que o painel web lê.
const _nomeDaOrigem = {
  OrigemDaTag.rfid: 'rfid',
  OrigemDaTag.codigoDeBarras: 'codigo_de_barras',
  OrigemDaTag.nfc: 'nfc',
};

const _nomeDoEstado = {
  EstadoDaConferencia.emAndamento: 'em_andamento',
  EstadoDaConferencia.concluida: 'concluida',
};

/// Converte a conferência no JSON da [versaoDoFormato].
///
/// As datas saem em ISO 8601, em UTC e com milissegundos. Armadilha: no
/// navegador, o `DateTime` do Dart só tem milissegundos. Com microssegundos
/// no JSON, o painel web e o app leriam datas diferentes para o mesmo texto.
///
/// O bloco `resumo` repete números que o leitor pode calcular. Ele existe
/// para outros consumidores (um relatório, uma consulta no banco do
/// servidor). [decodificarConferencia] ignora o bloco e recalcula os números.
Map<String, Object?> codificarConferencia(RegistroDeConferencia c) {
  final resultado = c.resultado;
  return {
    'formato': versaoDoFormato,
    'id': c.id,
    'sala': {'codigo': c.codigoDaSala, 'nome': c.nomeDaSala},
    'operador': c.operador,
    'estado': _nomeDoEstado[c.estado],
    'inicio': _data(c.inicio),
    'fim': c.fim == null ? null : _data(c.fim!),
    // Ordenados: o mesmo registro gera sempre o mesmo texto. Isso ajuda a
    // comparar envios repetidos com a mesma chave de idempotência.
    'esperados': c.esperados.toList()..sort(),
    'leituras': [
      for (final l in c.leituras)
        {
          'codigo': l.codigo,
          'origem': _nomeDaOrigem[l.origem],
          'primeiraLeitura': _data(l.primeiraLeitura),
          'rssi': l.rssi,
          'vezes': l.vezes,
        },
    ],
    'resumo': {
      'lidos': c.leituras.length,
      'encontrados': resultado.encontrados.length,
      'faltando': resultado.faltando.toList()..sort(),
      'sobrando': resultado.sobrando.toList()..sort(),
      'totalDeLeituras': c.totalDeLeituras,
    },
  };
}

/// [codificarConferencia] em texto, para o corpo do HTTP.
String codificarConferenciaEmTexto(RegistroDeConferencia c) =>
    jsonEncode(codificarConferencia(c));

/// Lê o JSON de uma conferência.
///
/// Devolve [Falha] com [VersaoNaoSuportada] para uma versão mais nova e com
/// [CampoInvalido] para um campo obrigatório ausente ou com o tipo errado.
/// Os campos desconhecidos são ignorados (veja [versaoDoFormato]).
Resultado<RegistroDeConferencia, ErroDeFormato> decodificarConferencia(
  Map<String, Object?> json,
) {
  final versao = json['formato'];
  if (versao is! int || versao < 1) {
    return const Falha(CampoInvalido('formato'));
  }
  if (versao > versaoDoFormato) return Falha(VersaoNaoSuportada(versao));
  try {
    final sala = _mapa(json, 'sala');
    return Sucesso(
      RegistroDeConferencia(
        id: _texto(json, 'id'),
        codigoDaSala: _texto(sala, 'codigo', 'sala.codigo'),
        nomeDaSala: _texto(sala, 'nome', 'sala.nome'),
        operador: _opcional<String>(json, 'operador'),
        inicio: _dataDe(json, 'inicio'),
        fim: json['fim'] == null ? null : _dataDe(json, 'fim'),
        esperados: _lista(json, 'esperados').map((e) {
          if (e is! String) throw const _Invalido('esperados');
          return e;
        }).toSet(),
        leituras: [
          for (final item in _lista(json, 'leituras'))
            _leitura(item is Map<String, Object?> ? item : null),
        ],
      ),
    );
  } on _Invalido catch (e) {
    return Falha(CampoInvalido(e.campo));
  }
}

/// [decodificarConferencia] a partir do texto. Um texto que não é JSON vira
/// `CampoInvalido('json')`.
Resultado<RegistroDeConferencia, ErroDeFormato> decodificarConferenciaDeTexto(
  String texto,
) {
  final Object? json;
  try {
    json = jsonDecode(texto);
  } on FormatException {
    return const Falha(CampoInvalido('json'));
  }
  if (json is! Map<String, Object?>) return const Falha(CampoInvalido('json'));
  return decodificarConferencia(json);
}

LeituraRegistrada _leitura(Map<String, Object?>? json) {
  if (json == null) throw const _Invalido('leituras');
  final nomeDaOrigem = _texto(json, 'origem', 'leituras.origem');
  final origem = _nomeDaOrigem.entries
      .where((e) => e.value == nomeDaOrigem)
      .map((e) => e.key)
      .firstOrNull;
  if (origem == null) throw const _Invalido('leituras.origem');
  final vezes = _opcional<int>(json, 'vezes', 'leituras.vezes') ?? 1;
  if (vezes < 1) throw const _Invalido('leituras.vezes');
  return LeituraRegistrada(
    codigo: _texto(json, 'codigo', 'leituras.codigo'),
    origem: origem,
    primeiraLeitura: _dataDe(
      json,
      'primeiraLeitura',
      'leituras.primeiraLeitura',
    ),
    rssi: _opcional<int>(json, 'rssi', 'leituras.rssi'),
    vezes: vezes,
  );
}

String _data(DateTime d) {
  final utc = d.toUtc();
  // Corta os microssegundos (veja codificarConferencia).
  return DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
    utc.second,
    utc.millisecond,
  ).toIso8601String();
}

final class _Invalido implements Exception {
  const _Invalido(this.campo);

  final String campo;
}

String _texto(Map<String, Object?> json, String chave, [String? campo]) {
  final valor = json[chave];
  if (valor is! String || valor.isEmpty) throw _Invalido(campo ?? chave);
  return valor;
}

T? _opcional<T>(Map<String, Object?> json, String chave, [String? campo]) {
  final valor = json[chave];
  if (valor == null) return null;
  if (valor is! T) throw _Invalido(campo ?? chave);
  return valor as T;
}

Map<String, Object?> _mapa(Map<String, Object?> json, String chave) {
  final valor = json[chave];
  if (valor is! Map<String, Object?>) throw _Invalido(chave);
  return valor;
}

List<Object?> _lista(Map<String, Object?> json, String chave) {
  final valor = json[chave];
  if (valor is! List<Object?>) throw _Invalido(chave);
  return valor;
}

DateTime _dataDe(Map<String, Object?> json, String chave, [String? campo]) {
  final data = DateTime.tryParse(_texto(json, chave, campo));
  if (data == null) throw _Invalido(campo ?? chave);
  return data;
}
