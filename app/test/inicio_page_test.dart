import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/inicio/inicio_page.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

void main() {
  testWidgets('mostra o estado do NFC e consulta de novo', (tester) async {
    final leitor = LeitorNfcFake(EstadoNfc.desligado);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [leitorNfcProvider.overrideWithValue(leitor)],
        child: const MaterialApp(home: InicioPage()),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Desligado'), findsOneWidget);

    leitor.atual = EstadoNfc.ligado;
    await tester.tap(find.byTooltip('Consultar de novo'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Ligado'), findsOneWidget);
  });
}
