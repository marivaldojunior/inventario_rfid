/// Estado do NFC no aparelho.
enum EstadoNfc { indisponivel, desligado, ligado }

/// Consulta o NFC do aparelho.
///
/// O app depende desta interface, não do plugin. Assim os testes usam o
/// [LeitorNfcFake] e rodam sem aparelho.
abstract interface class LeitorNfc {
  Future<EstadoNfc> estado();
}

/// Implementação em memória para testes.
final class LeitorNfcFake implements LeitorNfc {
  LeitorNfcFake([this.atual = EstadoNfc.ligado]);

  EstadoNfc atual;

  @override
  Future<EstadoNfc> estado() async => atual;
}
