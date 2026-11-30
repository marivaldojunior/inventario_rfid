import 'dart:math';

/// Gera um UUID versão 4 (aleatório), no formato da RFC 9562.
///
/// O aparelho gera os ids das conferências e as chaves de idempotência sem
/// rede, então os valores precisam ser únicos entre todos os aparelhos.
///
/// Decisões:
/// - Sem o pacote `uuid`: são poucas linhas, e o `_core` (compartilhado com o
///   painel web) continua sem dependências.
/// - [Random.secure] por padrão. Com um `Random()` comum, a semente vem do
///   relógio, e 2 coletores ligados juntos podem gerar as mesmas chaves. Passe
///   um [random] com semente só nos testes.
String gerarUuidV4([Random? random]) {
  final r = random ?? Random.secure();
  // Um byte por vez: no JavaScript, os operadores de bits usam só 32 bits.
  final bytes = List<int>.generate(16, (_) => r.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // Versão 4.
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // Variante da RFC (bits 10xx).
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
