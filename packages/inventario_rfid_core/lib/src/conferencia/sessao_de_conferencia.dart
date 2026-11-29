import '../leitura/leitor_de_tags.dart';
import 'conferencia.dart';

/// Uma conferência em andamento numa sala.
///
/// A sessão guarda os códigos únicos e o total de leituras. A diferença entre
/// os dois mostra quantas leituras eram repetidas, um número útil para
/// calibrar a potência da antena na Fase 3 (potência alta demais lê tags de
/// outras salas; baixa demais perde tags).
///
/// A sessão é a **única** regra de duplicados do app (ADR 0003): uma tag lida
/// de novo na mesma sessão não conta 2 vezes, venha ela no mesmo lote, em
/// outro lote ou de outra fonte. O Kotlin e os adaptadores não removem
/// repetidos. Eles só normalizam o código (veja `normalizarEpc`), para que a
/// mesma tag tenha sempre o mesmo texto.
final class SessaoDeConferencia {
  SessaoDeConferencia({required this.sala, required this.esperados});

  final String sala;
  final Set<String> esperados;

  final _lidos = <String>{};
  var _totalDeLeituras = 0;

  int get totalDeLeituras => _totalDeLeituras;

  int get codigosUnicos => _lidos.length;

  int get leiturasRepetidas => _totalDeLeituras - _lidos.length;

  /// Registra um lote e devolve quantos códigos novos ele trouxe.
  int registrar(List<LeituraDeTag> lote) {
    _totalDeLeituras += lote.length;
    final antes = _lidos.length;
    _lidos.addAll(lote.map((l) => l.codigo));
    return _lidos.length - antes;
  }

  ResultadoConferencia get resultado =>
      conferir(esperados: esperados, lidos: _lidos);
}
