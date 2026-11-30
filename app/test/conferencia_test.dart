import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_notifier.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_page.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio/offline.dart';

void main() {
  final sala = Sala(
    codigo: 'T1',
    nome: 'Sala de teste',
    esperados: {'A', 'B', 'C'},
    presentesNaSimulacao: ['A', 'B', 'X'],
  );

  // O teste controla o simulador: cada `emitirLote()` é um lote, sem timer.
  late SimuladorDeLeitor simulador;

  Future<void> abrir(WidgetTester tester) async {
    simulador = SimuladorDeLeitor(
      presentes: sala.presentesNaSimulacao,
      tamanhoDoLote: 3,
      chanceDeRepeticao: 0,
      intervalo: const Duration(days: 1), // O timer não dispara no teste.
      semente: 1,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fabricaDeLeitorProvider.overrideWithValue((_, _) => simulador),
          ...sobrescritasOffline(),
        ],
        child: MaterialApp(home: ConferenciaPage(sala: sala)),
      ),
    );
  }

  testWidgets('mostra faltando e sobrando depois de um lote', (tester) async {
    await abrir(tester);
    expect(find.text('Iniciar leitura'), findsOneWidget);

    await tester.tap(find.text('Iniciar leitura'));
    await tester.pump();
    simulador.emitirLote();
    await tester.pump();

    expect(find.text('2/3'), findsOneWidget); // Encontrados: A e B.
    expect(find.text('Faltando (1)'), findsOneWidget);
    expect(find.text('Sobrando (de outra sala) (1)'), findsOneWidget);
    expect(find.text('Parar'), findsOneWidget);

    await tester.tap(find.text('Parar'));
    await tester.pump();
    expect(find.text('Continuar'), findsOneWidget);
    await simulador.fechar();
  });

  test('EPC de exemplo tem 24 dígitos hexadecimais', () {
    expect(epc(1), 'E28011700000020000000001');
    expect(epc(205), hasLength(24));
  });
}
