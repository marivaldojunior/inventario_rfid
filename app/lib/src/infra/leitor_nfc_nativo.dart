import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';

/// Adaptador entre o plugin nativo e a interface do `_core`. É o único lugar
/// do app que conhece os tipos gerados pelo Pigeon (`...Msg`).
final class LeitorNfcNativo implements LeitorNfc {
  LeitorNfcNativo({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;

  @override
  Future<EstadoNfc> estado() async => switch (await _plataforma.estadoNfc()) {
    EstadoNfcMsg.indisponivel => EstadoNfc.indisponivel,
    EstadoNfcMsg.desligado => EstadoNfc.desligado,
    EstadoNfcMsg.ligado => EstadoNfc.ligado,
  };
}
