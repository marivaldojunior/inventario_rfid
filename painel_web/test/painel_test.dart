import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_web/main.dart';
import 'package:inventario_rfid_web/src/dados/fonte_de_conferencias.dart';
import 'package:inventario_rfid_web/src/providers.dart';
import 'package:material_ui/material_ui.dart';

/// Fonte controlada pelo teste: os dados de exemplo ou um erro.
final class _FonteFake implements FonteDeConferencias {
  bool falhar = false;
  int cargas = 0;

  @override
  String get descricao => 'fonte de teste';

  @override
  Future<CargaDeConferencias> carregar() async {
    cargas++;
    if (falhar) throw Exception('servidor fora do ar');
    return lerListaDeConferencias(
      File('assets/conferencias_exemplo.json').readAsStringSync(),
    );
  }
}

const _idComFalta = '8a2d4e6f-1b3c-4d5e-8f9a-0b1c2d3e4f02';

void main() {
  late _FonteFake fonte;

  setUp(() => fonte = _FonteFake());

  Future<void> abrir(
    WidgetTester tester, {
    required Size tamanho,
    String local = '/',
  }) async {
    tester.view.physicalSize = tamanho;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fonteProvider.overrideWithValue(fonte)],
        child: PainelApp(localizacaoInicial: local),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Rola o detalhe até o histórico da sala. O `ListView` só constrói os
  /// itens perto da área visível, então o texto não existe antes da rolagem.
  Future<void> verHistoricoDaSala(WidgetTester tester) async {
    final detalhe = find
        .descendant(
          of: find.byKey(const Key('detalhe')),
          matching: find.byType(Scrollable),
        )
        .first;
    final historico = find.text('Outras conferências da sala 201');
    await tester.scrollUntilVisible(historico, 300, scrollable: detalhe);
    expect(historico, findsOneWidget);
  }

  testWidgets('desktop: a lista e o detalhe ficam lado a lado', (tester) async {
    await abrir(tester, tamanho: const Size(1280, 900));

    expect(find.text('6 de 6 conferências'), findsOneWidget);
    expect(find.text('Selecione uma conferência na lista.'), findsOneWidget);
    expect(find.text('2 registro(s) ignorado(s)'), findsOneWidget);

    await tester.tap(find.text('Sala 201 · Laboratório'));
    await tester.pumpAndSettle();

    // A lista continua na tela, e o detalhe mostra a sobra de outra sala.
    expect(find.text('6 de 6 conferências'), findsOneWidget);
    expect(find.text('E28011606000020400009999'), findsWidgets);
    await verHistoricoDaSala(tester);
  });

  testWidgets('celular: o detalhe ocupa a tela e volta para a lista', (
    tester,
  ) async {
    await abrir(tester, tamanho: const Size(400, 800));

    await tester.tap(find.text('Sala 201 · Laboratório'));
    await tester.pumpAndSettle();

    expect(find.text('6 de 6 conferências'), findsNothing);
    await verHistoricoDaSala(tester);

    await tester.tap(find.byTooltip('Voltar para a lista'));
    await tester.pumpAndSettle();
    expect(find.text('6 de 6 conferências'), findsOneWidget);
  });

  testWidgets('um link direto abre a conferência', (tester) async {
    await abrir(
      tester,
      tamanho: const Size(1280, 900),
      local: '/conferencias/$_idComFalta',
    );

    expect(find.text('Faltando'), findsOneWidget);
    expect(find.text('PAT-0004'), findsOneWidget);
  });

  testWidgets('um link com um id desconhecido avisa e não quebra', (
    tester,
  ) async {
    await abrir(
      tester,
      tamanho: const Size(400, 800),
      local: '/conferencias/nao-existe',
    );

    expect(
      find.text('A conferência nao-existe não foi encontrada.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ver todas as conferências'));
    await tester.pumpAndSettle();
    expect(find.text('6 de 6 conferências'), findsOneWidget);
  });

  testWidgets('os filtros reduzem a lista, e "Limpar" volta tudo', (
    tester,
  ) async {
    await abrir(tester, tamanho: const Size(1280, 900));

    await tester.tap(find.text('Com divergência'));
    await tester.pumpAndSettle();
    expect(find.text('3 de 6 conferências'), findsOneWidget);

    await tester.tap(find.text('Em andamento'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 6 conferências'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'reuniões');
    await tester.pumpAndSettle();
    expect(find.text('1 de 6 conferências'), findsOneWidget);

    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('6 de 6 conferências'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('um erro mostra "Tentar de novo", que carrega outra vez', (
    tester,
  ) async {
    fonte.falhar = true;
    await abrir(tester, tamanho: const Size(1280, 900));

    expect(
      find.text('Não foi possível carregar as conferências.'),
      findsOneWidget,
    );
    // Sem retry automático: só a carga inicial.
    expect(fonte.cargas, 1);

    fonte.falhar = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('6 de 6 conferências'), findsOneWidget);
  });
}
