import 'package:flutter/services.dart';

/// Ambiente do app, escolhido pelo flavor do build (`--flavor dev|prod`).
///
/// O Flutter publica o flavor na constante [appFlavor]. Sem flavor (testes,
/// por exemplo), o ambiente é [dev].
enum Ambiente {
  dev(
    nomeDoApp: 'Inventário DEV',
    mostrarFaixa: true,
    servidorFalso: ConfiguracaoDoServidorFalso.doBuild(),
  ),
  prod(nomeDoApp: 'Inventário RFID', mostrarFaixa: false);

  const Ambiente({
    required this.nomeDoApp,
    required this.mostrarFaixa,
    this.servidorFalso,
  });

  /// Ambiente do build atual.
  static Ambiente get atual => deFlavor(appFlavor);

  /// Um flavor desconhecido ou ausente vira [dev], para nunca ligar o
  /// comportamento de produção por engano.
  static Ambiente deFlavor(String? flavor) => switch (flavor) {
    'prod' => prod,
    _ => dev,
  };

  final String nomeDoApp;

  /// Mostra a faixa "DEV" no canto da tela.
  final bool mostrarFaixa;

  /// Com um valor, o app envia as conferências ao servidor falso, em
  /// memória. Com `null`, usa o servidor HTTP em [urlDoServidor].
  final ConfiguracaoDoServidorFalso? servidorFalso;

  /// URL base do servidor HTTP. Passe com
  /// `--dart-define=URL_DO_SERVIDOR=https://.../api/`.
  ///
  /// O padrão usa o domínio `.invalid`, reservado pela RFC 2606: ele nunca
  /// resolve. Um build `prod` sem a URL falha o envio (e tenta de novo com
  /// backoff), em vez de enviar dados para um servidor de outra pessoa.
  String get urlDoServidor => const String.fromEnvironment(
    'URL_DO_SERVIDOR',
    defaultValue: 'https://inventario.exemplo.invalid/api/',
  );
}

/// Latência e falhas do servidor falso (flavor `dev`).
///
/// Os valores vêm do build, para testar a fila sem mudar o código:
///
/// ```text
/// flutter run --flavor dev --dart-define=SERVIDOR_FALSO_FALHAS_PCT=60
/// ```
final class ConfiguracaoDoServidorFalso {
  const ConfiguracaoDoServidorFalso({
    this.latencia = Duration.zero,
    this.chanceDeFalha = 0,
    this.chanceDeTimeout = 0,
    this.chanceDeRespostaPerdida = 0,
  });

  /// Os padrões geram falhas suficientes para ver o backoff na tela.
  const ConfiguracaoDoServidorFalso.doBuild()
    : latencia = const Duration(
        milliseconds: int.fromEnvironment(
          'SERVIDOR_FALSO_LATENCIA_MS',
          defaultValue: 800,
        ),
      ),
      chanceDeFalha =
          const int.fromEnvironment(
            'SERVIDOR_FALSO_FALHAS_PCT',
            defaultValue: 25,
          ) /
          100,
      chanceDeTimeout =
          const int.fromEnvironment(
            'SERVIDOR_FALSO_TIMEOUT_PCT',
            defaultValue: 5,
          ) /
          100,
      chanceDeRespostaPerdida =
          const int.fromEnvironment(
            'SERVIDOR_FALSO_PERDIDAS_PCT',
            defaultValue: 10,
          ) /
          100;

  final Duration latencia;
  final double chanceDeFalha;
  final double chanceDeTimeout;
  final double chanceDeRespostaPerdida;
}
