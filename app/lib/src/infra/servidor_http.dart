import 'package:http/http.dart' as http;
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

/// [ServidorDeConferencias] por HTTP (`package:http`). Pronto para o backend
/// real; hoje o flavor `dev` usa o `ServidorDeConferenciasFake` (ADR 0004).
///
/// O contrato esperado do servidor:
///
/// - `POST <urlBase>/conferencias`, corpo no formato JSON versionado do
///   `_core` (`codificarConferencia`) e o cabeçalho `Idempotency-Key`.
/// - `201`: conferência criada. `200`: a chave já existia (repetição).
/// - `409`: a mesma chave ainda está em processamento (tente depois).
/// - `422`: a chave já existia com outro conteúdo, ou o JSON é inválido.
///
/// O nome do cabeçalho e os códigos 409 e 422 seguem o rascunho da IETF
/// "The Idempotency-Key HTTP Header Field"
/// (draft-ietf-httpapi-idempotency-key-header).
final class ServidorDeConferenciasHttp implements ServidorDeConferencias {
  ServidorDeConferenciasHttp({required Uri urlBase, http.Client? cliente})
    : _endpoint = urlBase.resolve('conferencias'),
      _cliente = cliente ?? http.Client();

  final Uri _endpoint;
  final http.Client _cliente;

  @override
  Future<RespostaDoEnvio> enviar({
    required String chaveDeIdempotencia,
    required RegistroDeConferencia conferencia,
  }) async {
    // Sem timeout aqui: o `Sincronizador` aplica o tempo limite a qualquer
    // servidor. Armadilha: o timeout do Dart não cancela o pedido. O
    // servidor pode receber o envio depois que o app desistiu. É mais um
    // motivo para a chave de idempotência.
    final http.Response resposta;
    try {
      resposta = await _cliente.post(
        _endpoint,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Idempotency-Key': chaveDeIdempotencia,
        },
        body: codificarConferenciaEmTexto(conferencia),
      );
    } on http.ClientException catch (e) {
      // Sem rede, DNS ou conexão recusada. O `IOClient` converte a
      // `SocketException` do `dart:io` nesta exceção.
      return FalhaTemporaria('Sem conexão com o servidor: ${e.message}');
    }
    return classificarStatus(resposta.statusCode);
  }

  /// Fecha as conexões abertas.
  void fechar() => _cliente.close();
}

/// Converte o status HTTP numa [RespostaDoEnvio].
///
/// Os 4xx são permanentes (o mesmo pedido terá a mesma resposta), com 3
/// exceções que mudam com o tempo: 408 (o servidor desistiu de esperar),
/// 409 (a chave ainda está em processamento) e 429 (limite de pedidos).
RespostaDoEnvio classificarStatus(int status) => switch (status) {
  200 => const EnvioAceito(duplicado: true),
  >= 200 && < 300 => const EnvioAceito(),
  408 || 409 || 429 => FalhaTemporaria('HTTP $status'),
  >= 500 => FalhaTemporaria('HTTP $status'),
  _ => FalhaPermanente('HTTP $status'),
};
