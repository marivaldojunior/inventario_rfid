import 'dart:typed_data';

import 'plataforma_api.g.dart' as pigeon;
import 'plataforma_api.g.dart'
    show EstadoNfcMsg, PlataformaHostApi, ResultadoGravacaoMsg, TagNfcMsg;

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
}
