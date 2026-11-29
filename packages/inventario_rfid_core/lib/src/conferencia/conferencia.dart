/// Resultado da comparação entre os itens esperados e os itens lidos.
final class ResultadoConferencia {
  const ResultadoConferencia({
    required this.encontrados,
    required this.faltando,
    required this.sobrando,
  });

  final Set<String> encontrados;
  final Set<String> faltando;

  /// Itens lidos que não estavam na lista esperada.
  final Set<String> sobrando;

  /// Fração dos itens esperados que já foram lidos (1 quando não há itens).
  double get progresso {
    final total = encontrados.length + faltando.length;
    return total == 0 ? 1 : encontrados.length / total;
  }

  bool get completa => faltando.isEmpty;
}

/// Compara os [esperados] com os [lidos]. Leituras repetidas contam uma vez.
ResultadoConferencia conferir({
  required Set<String> esperados,
  required Iterable<String> lidos,
}) {
  final unicos = lidos.toSet();
  return ResultadoConferencia(
    encontrados: esperados.intersection(unicos),
    faltando: esperados.difference(unicos),
    sobrando: unicos.difference(esperados),
  );
}
