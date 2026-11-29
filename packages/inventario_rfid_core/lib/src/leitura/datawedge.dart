import 'leitor_de_tags.dart';

/// Uma Intent de saída do DataWedge (coletor Zebra), com os extras crus.
///
/// É o espelho em Dart puro da `LeituraDataWedgeMsg` do Pigeon: o `_core` não
/// conhece o plugin. O adaptador do app converte uma na outra.
///
/// Fonte dos extras: "Intent Output" na documentação do DataWedge
/// (techdocs.zebra.com/datawedge/latest/guide/output/intent/).
final class IntentDataWedge {
  const IntentDataWedge({
    required this.dataHora,
    this.source,
    this.labelType,
    this.dataString,
    this.decodeData = const [],
  });

  /// `com.symbol.datawedge.source`: `scanner`, `rfid`, `msr`, `serial`,
  /// `voice` ou `simulscan`. A câmera e o imager também chegam como
  /// `scanner`.
  final String? source;

  /// `com.symbol.datawedge.label_type`, por exemplo `LABEL-TYPE-EAN13`.
  final String? labelType;

  /// `com.symbol.datawedge.data_string`.
  final String? dataString;

  /// `com.symbol.datawedge.decode_data`: os bytes crus, um item por leitura.
  final List<List<int>> decodeData;

  final DateTime dataHora;
}

/// Converte uma Intent do DataWedge em leituras de tag.
///
/// Regras (testadas em `datawedge_test.dart`):
///
/// 1. **Origem.** `rfid` vira [OrigemDaTag.rfid] e `scanner` vira
///    [OrigemDaTag.codigoDeBarras]. As outras origens (cartão magnético, voz,
///    porta serial) não identificam itens e são ignoradas.
/// 2. **Texto.** O `data_string` é a fonte principal. O `decode_data` só
///    entra quando o `data_string` vem vazio. Motivo: a documentação define o
///    `data_string` como os caracteres lidos, já com a formatação do perfil, e
///    o `decode_data` como os bytes "sem modificação", cujo formato no RFID a
///    documentação não detalha.
/// 3. **Vários EPCs numa Intent.** A página "RFID Input" diz que uma leitura
///    pode trazer várias tags, e que o DataWedge põe uma quebra de linha
///    depois de cada tag. Por isso o texto do RFID é separado por linha.
/// 4. **Normalização do EPC** com [normalizarEpc].
/// 5. **Código de barras:** um código por Intent, só sem os espaços nas
///    pontas. Um QR Code pode ter quebras de linha e letras minúsculas que
///    fazem parte do conteúdo.
///
/// Esta função **não** remove duplicados. A [SessaoDeConferencia] é a única
/// regra de duplicados do app (ADR 0003).
List<LeituraDeTag> interpretarDataWedge(IntentDataWedge intent) {
  final origem = switch (intent.source?.trim().toLowerCase()) {
    'rfid' => OrigemDaTag.rfid,
    'scanner' => OrigemDaTag.codigoDeBarras,
    _ => null,
  };
  if (origem == null) return const [];

  final dataString = intent.dataString;
  final textos = dataString != null && dataString.trim().isNotEmpty
      ? [dataString]
      : intent.decodeData.map(_bytesParaTexto);

  final codigos = switch (origem) {
    OrigemDaTag.rfid =>
      textos.expand((t) => t.split(_quebraDeLinha)).map(normalizarEpc),
    _ => textos.map((t) => t.trim()),
  };
  return [
    for (final codigo in codigos)
      if (codigo.isNotEmpty)
        LeituraDeTag(codigo: codigo, origem: origem, dataHora: intent.dataHora),
  ];
}

/// Converte um lote do Kotlin (várias Intents) numa lista de leituras.
List<LeituraDeTag> interpretarLoteDataWedge(Iterable<IntentDataWedge> lote) => [
  for (final intent in lote) ...interpretarDataWedge(intent),
];

/// Normaliza um EPC lido pelo RFID: sem espaços e com o hexadecimal em
/// maiúsculas.
///
/// Sem isso, `e280 1170 ...` e `E2801170...` contariam como 2 itens na
/// sessão. As variações aparecem quando a Basic Data Formatting do perfil
/// muda, ou quando o EPC chega de outra fonte (o `adb`, uma planilha).
///
/// Um texto que não é hexadecimal fica como está, só sem os espaços nas
/// pontas. Isso acontece com a opção "Enable hex to ASCII" do DataWedge
/// ligada: o EPC chega em ASCII, e maiúsculas e minúsculas fazem diferença.
String normalizarEpc(String bruto) {
  final semEspacos = bruto.replaceAll(_espacos, '');
  return _hex.hasMatch(semEspacos) ? semEspacos.toUpperCase() : bruto.trim();
}

final _quebraDeLinha = RegExp(r'[\r\n]+');
final _espacos = RegExp(r'\s+');
final _hex = RegExp(r'^[0-9A-Fa-f]+$');

/// Bytes ASCII imprimíveis viram texto. Outros bytes (um EPC binário) viram
/// hexadecimal, o formato que o resto do app usa.
String _bytesParaTexto(List<int> bytes) {
  final imprimivel = bytes.every(
    (b) => (b >= 0x20 && b <= 0x7E) || b == 0x0A || b == 0x0D || b == 0x09,
  );
  if (imprimivel) return String.fromCharCodes(bytes);
  return bytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();
}
