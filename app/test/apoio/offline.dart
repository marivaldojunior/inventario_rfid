import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:inventario_rfid_app/src/infra/monitor_de_rede.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

/// Rede controlada pelo teste.
final class MonitorDeRedeFake implements MonitorDeRede {
  MonitorDeRedeFake({this.atual = true});

  bool atual;
  final _mudancas = StreamController<bool>.broadcast();

  void mudar({required bool temRede}) {
    atual = temRede;
    _mudancas.add(temRede);
  }

  @override
  Stream<bool> get mudancas => _mudancas.stream;

  @override
  Future<bool> temRede() async => atual;
}

/// Troca o banco, o servidor e a rede por fakes.
///
/// Toda tela que abre ou conclui uma conferência precisa destes overrides:
/// sem eles, o app abriria o Drift num arquivo (com o `path_provider`, que
/// não existe no teste) e o servidor falso do `dev`, com 800 ms de latência.
List<Override> sobrescritasOffline({
  RepositorioDeConferencias? repositorio,
  ServidorDeConferencias? servidor,
  MonitorDeRede? rede,
  DateTime Function()? relogio,
}) => [
  repositorioProvider.overrideWithValue(
    repositorio ?? RepositorioDeConferenciasEmMemoria(),
  ),
  servidorProvider.overrideWithValue(servidor ?? ServidorDeConferenciasFake()),
  monitorDeRedeProvider.overrideWithValue(rede ?? MonitorDeRedeFake()),
  if (relogio != null) relogioProvider.overrideWithValue(relogio),
];
