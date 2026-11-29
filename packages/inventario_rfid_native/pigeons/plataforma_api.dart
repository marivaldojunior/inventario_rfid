// Contrato da ponte Flutter <-> Kotlin. O Pigeon lê este arquivo e gera o
// código Dart e Kotlin. Para gerar de novo, rode na raiz do monorepo:
//   dart run melos run pigeon
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/plataforma_api.g.dart',
    dartPackageName: 'inventario_rfid_native',
    kotlinOut:
        'android/src/main/kotlin/com/inventariorfid/inventario_rfid_native/PlataformaApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.inventariorfid.inventario_rfid_native',
    ),
  ),
)
/// Estado da permissão de câmera.
enum StatusPermissaoMsg { concedida, negada, negadaPermanentemente }

/// Formato do código lido pela câmera.
enum FormatoCodigoMsg {
  ean13,
  ean8,
  upcA,
  upcE,
  code128,
  code39,
  itf,
  qrCode,
  dataMatrix,
  outro,
}

/// Um código que **apareceu** na câmera: o mesmo código só chega de novo
/// depois de sair da imagem e voltar (veja `DetectorDeAparicao` no Kotlin).
class LeituraDeCodigoMsg {
  LeituraDeCodigoMsg({
    required this.valor,
    required this.formato,
    required this.timestampMs,
  });

  String valor;
  FormatoCodigoMsg formato;
  int timestampMs;
}

/// Estado do NFC no aparelho.
enum EstadoNfcMsg { indisponivel, desligado, ligado }

/// Tag NFC lida pelo Reader Mode. Só dados crus: o Dart decodifica o texto
/// NDEF e decide se a tag é de uma sala.
class TagNfcMsg {
  TagNfcMsg({
    required this.uid,
    required this.tecnologias,
    required this.timestampMs,
    this.payloadTexto,
  });

  Uint8List uid;

  /// Nomes curtos das tecnologias (`NfcA`, `Ndef`, `MifareUltralight`...).
  List<String> tecnologias;

  /// Payload do primeiro registro NDEF Text, ou `null` quando não existe.
  Uint8List? payloadTexto;

  int timestampMs;
}

/// Motivo de uma gravação sem sucesso.
enum ErroGravacaoMsg {
  nfcIndisponivel,
  nfcDesligado,
  tagIncompativel,
  somenteLeitura,
  semEspaco,
  tagPerdida,
  falhaDeComunicacao,
  cancelada,
}

/// Resultado da gravação: [erro] `null` = sucesso.
class ResultadoGravacaoMsg {
  ResultadoGravacaoMsg({this.erro, this.uid, this.detalhe});

  ErroGravacaoMsg? erro;

  /// UID da tag gravada (só no sucesso).
  Uint8List? uid;

  /// Texto técnico para o log (mensagem da exceção, tamanho da tag...).
  String? detalhe;
}

/// Métodos que o Dart chama no Kotlin. Cada fase adiciona métodos aqui.
@HostApi()
abstract class PlataformaHostApi {
  EstadoNfcMsg estadoNfc();

  /// Liga o Reader Mode e envia cada tag em [tagsNfc].
  void iniciarLeituraNfc();

  void pararLeituraNfc();

  /// Grava um registro NDEF Text com o [payloadTexto] (já codificado pelo
  /// Dart) na próxima tag aproximada. Responde quando a gravação termina.
  @async
  ResultadoGravacaoMsg gravarNaProximaTag(Uint8List payloadTexto);

  void cancelarGravacao();

  StatusPermissaoMsg statusPermissaoCamera();

  @async
  StatusPermissaoMsg solicitarPermissaoCamera();

  /// Para de analisar os frames da câmera. O preview continua.
  void pausarCamera();

  void retomarCamera();
}

/// Fluxos do Kotlin para o Dart.
@EventChannelApi()
abstract class PlataformaEventApi {
  TagNfcMsg tagsNfc();

  /// Códigos de barras e QR Codes lidos pela câmera.
  LeituraDeCodigoMsg codigos();
}
