import 'dart:typed_data';

import 'plataforma_api.g.dart' as pigeon;
import 'plataforma_api.g.dart'
    show
        EstadoNfcMsg,
        LeituraDeCodigoMsg,
        LoteDataWedgeMsg,
        PlataformaHostApi,
        ResultadoGravacaoMsg,
        StatusPermissaoMsg,
        TagNfcMsg;

/// Fachada sobre o código gerado pelo Pigeon. O app usa esta classe por meio
/// de um adaptador das interfaces do pacote `_core`.
class PlataformaNativa {
  PlataformaNativa({PlataformaHostApi? api})
    : _api = api ?? PlataformaHostApi();

  final PlataformaHostApi _api;

  /// Um único EventChannel para o app todo, compartilhado entre os ouvintes.
  /// Cada `listen` direto no stream do Pigeon chamaria o `onListen` do Kotlin
  /// de novo e trocaria o sink.
  static final Stream<TagNfcMsg> _tags = pigeon.tagsNfc().asBroadcastStream();

  Future<EstadoNfcMsg> estadoNfc() => _api.estadoNfc();

  /// Tags lidas enquanto a leitura está ligada ([iniciarLeituraNfc]).
  Stream<TagNfcMsg> get tagsNfc => _tags;

  Future<void> iniciarLeituraNfc() => _api.iniciarLeituraNfc();

  Future<void> pararLeituraNfc() => _api.pararLeituraNfc();

  Future<ResultadoGravacaoMsg> gravarNaProximaTag(Uint8List payloadTexto) =>
      _api.gravarNaProximaTag(payloadTexto);

  Future<void> cancelarGravacao() => _api.cancelarGravacao();

  static final Stream<LeituraDeCodigoMsg> _codigos = pigeon
      .codigos()
      .asBroadcastStream();

  /// Códigos que aparecem na câmera, enquanto o `CameraPreviewNativa` está na
  /// tela e a análise não está pausada.
  Stream<LeituraDeCodigoMsg> get codigos => _codigos;

  Future<StatusPermissaoMsg> statusPermissaoCamera() =>
      _api.statusPermissaoCamera();

  Future<StatusPermissaoMsg> solicitarPermissaoCamera() =>
      _api.solicitarPermissaoCamera();

  Future<void> pausarCamera() => _api.pausarCamera();

  Future<void> retomarCamera() => _api.retomarCamera();

  // Uma instância só (o mesmo motivo de [_tags]), mas sem `asBroadcastStream`:
  // o stream do Pigeon já é broadcast e cancela o EventChannel quando o
  // último ouvinte sai. Assim o Kotlin recebe o `onCancel` e remove o
  // receiver. O `asBroadcastStream` manteria a assinatura aberta para sempre.
  static final Stream<LoteDataWedgeMsg> _lotesDataWedge = pigeon
      .lotesDataWedge();

  /// Intents do DataWedge (coletor Zebra), já agrupadas em lotes pelo Kotlin.
  ///
  /// O Kotlin só registra o receiver enquanto existe um ouvinte neste stream
  /// e a Activity está visível.
  Stream<LoteDataWedgeMsg> get lotesDataWedge => _lotesDataWedge;

  /// `true` num coletor Zebra (o pacote `com.symbol.datawedge` existe).
  Future<bool> dataWedgeDisponivel() => _api.dataWedgeDisponivel();

  Future<void> iniciarLeituraDataWedge() => _api.iniciarLeituraDataWedge();

  Future<void> pararLeituraDataWedge() => _api.pararLeituraDataWedge();
}
