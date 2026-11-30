import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/inicio/inicio_page.dart';
import 'package:inventario_rfid_app/src/features/nfc/gravar_tag_page.dart';
import 'package:inventario_rfid_app/src/features/nfc/identificar_sala_page.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'apoio/offline.dart';

void main() {
  testWidgets('mostra o estado do NFC e consulta de novo', (tester) async {
    // A tela inicial ficou mais longa (seletor da fonte e QR Code): uma tela
    // de teste mais alta mantém o cartão do NFC visível no ListView.
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final leitor = LeitorNfcFake(EstadoNfc.desligado);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leitorNfcProvider.overrideWithValue(leitor),
          ...sobrescritasOffline(),
        ],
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

  testWidgets('abre as telas de identificar e de gravar a tag', (tester) async {
    final leitor = LeitorNfcFake();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leitorNfcProvider.overrideWithValue(leitor),
          ...sobrescritasOffline(),
        ],
        child: const MaterialApp(home: InicioPage()),
      ),
    );

    await tester.tap(find.text('Identificar sala pela tag'));
    await tester.pumpAndSettle();
    expect(find.byType(IdentificarSalaPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gravar tag da sala'));
    await tester.pumpAndSettle();
    expect(find.byType(GravarTagPage), findsOneWidget);
    await leitor.fechar();
  });
}
