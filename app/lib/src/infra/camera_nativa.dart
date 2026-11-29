import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';

/// A câmera como mais um [LeitorDeTags]: cada código de barras ou QR Code que
/// aparece vira uma [LeituraDeTag] com origem [OrigemDaTag.codigoDeBarras].
///
/// Esta é a vantagem da interface do `_core`: a conferência, a sessão e a
/// tela não mudam. Só a fábrica do leitor escolhe entre o simulador RFID e a
/// câmera (e, desde a Fase 3, o coletor Zebra com o DataWedge).
///
/// Cada aparição vira um lote de 1 leitura. A câmera lê poucos códigos por
/// segundo, então juntar em lotes (como o RFID precisa) não traz ganho aqui.
final class LeitorDeTagsDaCamera implements LeitorDeTags {
  LeitorDeTagsDaCamera({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;

  @override
  Stream<List<LeituraDeTag>> get lotes => _plataforma.codigos.map(
    (msg) => [
      LeituraDeTag(
        codigo: msg.valor,
        origem: OrigemDaTag.codigoDeBarras,
        dataHora: DateTime.fromMillisecondsSinceEpoch(msg.timestampMs),
      ),
    ],
  );

  /// A câmera liga com o preview. "Iniciar" só volta a analisar os frames.
  @override
  Future<void> iniciar() => _plataforma.retomarCamera();

  /// Pausa a análise. O preview continua na tela.
  @override
  Future<void> parar() => _plataforma.pausarCamera();
}

/// Garante a permissão de câmera antes de abrir uma tela com preview.
abstract interface class PermissaoDaCamera {
  /// Devolve `true` quando a câmera pode abrir (pede a permissão se precisar).
  Future<bool> garantir();
}

final class PermissaoDaCameraNativa implements PermissaoDaCamera {
  PermissaoDaCameraNativa({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;

  @override
  Future<bool> garantir() async {
    if (await _plataforma.statusPermissaoCamera() ==
        StatusPermissaoMsg.concedida) {
      return true;
    }
    return await _plataforma.solicitarPermissaoCamera() ==
        StatusPermissaoMsg.concedida;
  }
}
