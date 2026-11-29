/// Resultado de uma operação que pode falhar sem lançar exceção.
///
/// Os parsers e o leitor NFC devolvem [Resultado] em vez de lançar exceções:
/// uma tag sem texto ou uma tag que sai do campo durante a gravação são casos
/// esperados, não erros de programação. O `switch` sobre a classe selada
/// obriga quem chama a tratar a falha. (O mesmo tipo existe no App 1.)
sealed class Resultado<S, F> {
  const Resultado();

  /// `true` quando o resultado é um [Sucesso].
  bool get ehSucesso => this is Sucesso<S, F>;

  /// O valor do sucesso, ou `null` quando o resultado é uma [Falha].
  S? get valorOuNull => switch (this) {
    Sucesso(:final valor) => valor,
    Falha() => null,
  };
}

/// Resultado com valor.
final class Sucesso<S, F> extends Resultado<S, F> {
  const Sucesso(this.valor);

  final S valor;

  @override
  bool operator ==(Object other) =>
      other is Sucesso<S, F> && other.valor == valor;

  @override
  int get hashCode => valor.hashCode;

  @override
  String toString() => 'Sucesso($valor)';
}

/// Resultado com o motivo da falha.
final class Falha<S, F> extends Resultado<S, F> {
  const Falha(this.motivo);

  final F motivo;

  @override
  bool operator ==(Object other) =>
      other is Falha<S, F> && other.motivo == motivo;

  @override
  int get hashCode => motivo.hashCode;

  @override
  String toString() => 'Falha($motivo)';
}
