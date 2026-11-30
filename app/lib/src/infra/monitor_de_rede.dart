import 'package:connectivity_plus/connectivity_plus.dart';

/// Avisa quando o aparelho ganha ou perde uma rede.
///
/// Armadilha: "ter rede" **não** é "ter internet". O `connectivity_plus`
/// informa o tipo da interface (Wi-Fi, dados móveis, Ethernet), e não testa
/// a internet. Um Wi-Fi com portal de login ou sem saída para a internet
/// conta como rede. Por isso, o worker usa este sinal só como **gatilho**
/// para tentar. O resultado real vem do envio, e uma falha segue o backoff.
/// (Fonte: README do `connectivity_plus` em pub.dev.)
abstract interface class MonitorDeRede {
  /// `true` quando uma rede aparece; `false` quando a última some.
  Stream<bool> get mudancas;

  Future<bool> temRede();
}

/// [MonitorDeRede] com o `connectivity_plus`.
final class MonitorDeRedeConnectivity implements MonitorDeRede {
  MonitorDeRedeConnectivity([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<bool> get mudancas =>
      // `distinct`: o Android avisa também uma troca de Wi-Fi para dados
      // móveis. Para o worker, só importa a passagem de "sem rede" para
      // "com rede".
      _connectivity.onConnectivityChanged.map(_temRede).distinct();

  @override
  Future<bool> temRede() async =>
      _temRede(await _connectivity.checkConnectivity());

  // Desde a versão 6, o plugin devolve uma lista: o aparelho pode estar no
  // Wi-Fi e nos dados móveis ao mesmo tempo.
  static bool _temRede(List<ConnectivityResult> resultados) =>
      resultados.any((r) => r != ConnectivityResult.none);
}
