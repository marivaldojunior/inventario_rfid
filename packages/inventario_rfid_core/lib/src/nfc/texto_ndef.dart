import 'dart:convert';
import 'dart:typed_data';

import '../resultado.dart';

/// Texto de um registro NDEF do tipo Text (RTD "T" do NFC Forum).
final class TextoNdef {
  const TextoNdef({required this.texto, required this.idioma});

  final String texto;

  /// Código do idioma (IANA), por exemplo `pt` ou `pt-BR`.
  final String idioma;

  @override
  bool operator ==(Object other) =>
      other is TextoNdef && other.texto == texto && other.idioma == idioma;

  @override
  int get hashCode => Object.hash(texto, idioma);

  @override
  String toString() => 'TextoNdef($idioma, $texto)';
}

/// Por que o payload não é um registro de texto válido.
enum FalhaTextoNdef {
  /// Payload sem nenhum byte.
  vazio,

  /// O byte de status indica um idioma maior que o payload, ou o idioma não
  /// é ASCII.
  cabecalhoInvalido,

  /// Os bytes do texto não são UTF-8 (ou UTF-16) válidos.
  codificacaoInvalida,
}

// Byte de status do registro Text (NFC Forum, "Text Record Type Definition"):
//   bit 7    → 0 = texto em UTF-8, 1 = texto em UTF-16
//   bit 6    → reservado (o padrão pede 0)
//   bits 5-0 → tamanho do código do idioma, em bytes (0 a 63)
const _bitUtf16 = 0x80;
const _mascaraTamanhoIdioma = 0x3F;

/// Decodifica o payload de um registro NDEF Text.
///
/// Decisão: o Kotlin entrega o payload **cru** e o Dart decodifica. Assim a
/// regra do formato tem teste unitário, sem aparelho e sem tag. O Android tem
/// só o `NdefRecord.createTextRecord` para criar; para ler, todo app precisa
/// fazer este parse à mão de qualquer forma.
///
/// O bit 6 (reservado) é ignorado: algumas ferramentas de gravação gravam esse
/// bit errado, e ele não muda o significado do texto.
Resultado<TextoNdef, FalhaTextoNdef> decodificarTextoNdef(List<int> payload) {
  if (payload.isEmpty) return const Falha(FalhaTextoNdef.vazio);

  final status = payload[0];
  final tamanhoIdioma = status & _mascaraTamanhoIdioma;
  final inicioTexto = 1 + tamanhoIdioma;
  if (inicioTexto > payload.length) {
    return const Falha(FalhaTextoNdef.cabecalhoInvalido);
  }

  final String idioma;
  try {
    idioma = ascii.decode(payload.sublist(1, inicioTexto));
  } on FormatException {
    return const Falha(FalhaTextoNdef.cabecalhoInvalido);
  }

  final bytes = payload.sublist(inicioTexto);
  final texto = (status & _bitUtf16) != 0
      ? _decodificarUtf16(bytes)
      : _decodificarUtf8(bytes);
  if (texto == null) return const Falha(FalhaTextoNdef.codificacaoInvalida);
  return Sucesso(TextoNdef(texto: texto, idioma: idioma));
}

/// Cria o payload de um registro NDEF Text em UTF-8.
///
/// Decisão: o app sempre grava em UTF-8. Para o texto `sala:101`, o UTF-8 usa
/// 1 byte por caractere e o UTF-16 usa 2. Numa tag NTAG213 (144 bytes) cada
/// byte conta.
///
/// Lança [ArgumentError] se o [idioma] não for ASCII ou tiver mais de 63
/// bytes. Isso é um erro de programação, não um dado inválido de tag.
Uint8List codificarTextoNdef(String texto, {String idioma = 'pt'}) {
  final List<int> bytesIdioma;
  try {
    bytesIdioma = ascii.encode(idioma);
  } on ArgumentError {
    throw ArgumentError.value(idioma, 'idioma', 'precisa ser ASCII');
  }
  if (bytesIdioma.length > _mascaraTamanhoIdioma) {
    throw ArgumentError.value(idioma, 'idioma', 'tem mais de 63 bytes');
  }
  return Uint8List.fromList([
    bytesIdioma.length, // bit 7 = 0: UTF-8.
    ...bytesIdioma,
    ...utf8.encode(texto),
  ]);
}

String? _decodificarUtf8(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

/// UTF-16 com BOM opcional. Sem BOM, o padrão do NFC Forum é big-endian.
String? _decodificarUtf16(List<int> bytes) {
  if (bytes.length.isOdd) return null;
  var inicio = 0;
  var bigEndian = true;
  if (bytes.length >= 2) {
    if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
      inicio = 2;
    } else if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
      inicio = 2;
      bigEndian = false;
    }
  }
  final unidades = <int>[
    for (var i = inicio; i < bytes.length; i += 2)
      bigEndian
          ? (bytes[i] << 8) | bytes[i + 1]
          : (bytes[i + 1] << 8) | bytes[i],
  ];
  // As strings do Dart já são UTF-16: os pares substitutos (emojis, por
  // exemplo) se juntam sozinhos.
  return String.fromCharCodes(unidades);
}
