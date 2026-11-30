import '../leitura/leitor_de_tags.dart';
import 'conferencia.dart';
import 'registro_de_conferencia.dart';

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

  /// Recria a sessão a partir das leituras salvas (Fase 4: retomada depois
  /// que o app fechou). As próximas leituras continuam a mesma contagem.
  SessaoDeConferencia.retomada({
    required this.sala,
    required this.esperados,
    required Iterable<LeituraRegistrada> leituras,
  }) {
    for (final l in leituras) {
      _primeiras[l.codigo] = LeituraDeTag(
        codigo: l.codigo,
        origem: l.origem,
        dataHora: l.primeiraLeitura,
        rssi: l.rssi,
      );
      _vezes[l.codigo] = l.vezes;
      _totalDeLeituras += l.vezes;
    }
  }

  final String sala;
  final Set<String> esperados;

  // Um Map (e não um Set) desde a Fase 4: a conferência salva precisa da
  // origem e da hora da primeira leitura de cada código. O Map do Dart
  // mantém a ordem de inserção, então a lista sai na ordem da leitura.
  final _primeiras = <String, LeituraDeTag>{};
  final _vezes = <String, int>{};
  var _totalDeLeituras = 0;

  int get totalDeLeituras => _totalDeLeituras;

  int get codigosUnicos => _primeiras.length;

  int get leiturasRepetidas => _totalDeLeituras - _primeiras.length;

  /// Registra um lote e devolve quantos códigos novos ele trouxe.
  int registrar(List<LeituraDeTag> lote) {
    _totalDeLeituras += lote.length;
    final antes = _primeiras.length;
    for (final leitura in lote) {
      _primeiras.putIfAbsent(leitura.codigo, () => leitura);
      _vezes.update(leitura.codigo, (v) => v + 1, ifAbsent: () => 1);
    }
    return _primeiras.length - antes;
  }

  ResultadoConferencia get resultado =>
      conferir(esperados: esperados, lidos: _primeiras.keys);

  /// Um código por entrada, na ordem da primeira leitura, para salvar.
  List<LeituraRegistrada> get leituras => [
    for (final l in _primeiras.values)
      LeituraRegistrada(
        codigo: l.codigo,
        origem: l.origem,
        primeiraLeitura: l.dataHora,
        rssi: l.rssi,
        vezes: _vezes[l.codigo]!,
      ),
  ];
}
