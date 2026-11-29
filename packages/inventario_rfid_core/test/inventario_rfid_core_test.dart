import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  test('separa encontrados, faltando e sobrando', () {
    final r = conferir(esperados: {'A', 'B', 'C'}, lidos: ['A', 'C', 'X']);

    expect(r.encontrados, {'A', 'C'});
    expect(r.faltando, {'B'});
    expect(r.sobrando, {'X'});
    expect(r.progresso, closeTo(2 / 3, 1e-9));
    expect(r.completa, isFalse);
  });

  test('leituras repetidas contam uma vez', () {
    final r = conferir(esperados: {'A'}, lidos: ['A', 'A', 'A']);

    expect(r.encontrados, {'A'});
    expect(r.completa, isTrue);
  });

  test('lista esperada vazia tem progresso 1', () {
    expect(conferir(esperados: {}, lidos: ['X']).progresso, 1);
  });

  test('o fake do NFC devolve o estado configurado', () async {
    final leitor = LeitorNfcFake(EstadoNfc.desligado);

    expect(await leitor.estado(), EstadoNfc.desligado);
  });
}
