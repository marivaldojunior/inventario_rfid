import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_notifier.dart';
import 'package:inventario_rfid_app/src/features/nfc/gravar_tag_page.dart';
import 'package:inventario_rfid_app/src/features/nfc/identificar_sala_page.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio/offline.dart';

void main() {
  late LeitorNfcFake leitor;

  setUp(() => leitor = LeitorNfcFake());
  tearDown(() => leitor.fechar());

  Future<void> abrir(WidgetTester tester, Widget pagina) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leitorNfcProvider.overrideWithValue(leitor),
          ...sobrescritasOffline(),
        ],
        child: MaterialApp(home: pagina),
      ),
    );
    await tester.pump();
  }

  /// Aproxima uma tag e espera o stream e o rebuild.
  Future<void> aproximar(WidgetTester tester, String? texto) async {
    leitor.aproximar(LeitorNfcFake.tagComTexto(texto));
    await tester.pump();
    await tester.pump();
  }

  group('Identificar sala', () {
    testWidgets('a tag da sala abre a conferência', (tester) async {
      await abrir(tester, const IdentificarSalaPage());
      expect(leitor.lendo, isTrue);

      await aproximar(tester, 'sala:205');
      await tester.pumpAndSettle();

      expect(find.text('Sala 205 — Almoxarifado'), findsOneWidget);
      expect(find.text('Iniciar leitura'), findsOneWidget);
      // A tela de identificação saiu, e a leitura NFC desligou.
      expect(find.byType(IdentificarSalaPage), findsNothing);
      expect(leitor.lendo, isFalse);
    });

    testWidgets('avisa tag de sala desconhecida e continua lendo', (
      tester,
    ) async {
      await abrir(tester, const IdentificarSalaPage());

      await aproximar(tester, 'sala:999');

      expect(find.textContaining('desconhecida: sala:999'), findsOneWidget);
      expect(leitor.lendo, isTrue);

      // A próxima tag ainda funciona.
      await aproximar(tester, 'sala:101');
      await tester.pumpAndSettle();
      expect(find.text('Sala 101 — Escritório'), findsOneWidget);
    });

    testWidgets('avisa tag vazia e tag de outro sistema', (tester) async {
      await abrir(tester, const IdentificarSalaPage());

      await aproximar(tester, null);
      expect(find.textContaining('A tag está vazia'), findsOneWidget);

      await aproximar(tester, 'https://exemplo.com');
      expect(find.textContaining('não é de uma sala'), findsOneWidget);
      expect(find.textContaining('UID 04:A1:B2'), findsOneWidget);
    });

    testWidgets('avisa NFC desligado', (tester) async {
      leitor.atual = EstadoNfc.desligado;
      await abrir(tester, const IdentificarSalaPage());

      expect(find.textContaining('NFC está desligado'), findsOneWidget);
    });

    testWidgets('sair da tela desliga a leitura', (tester) async {
      await abrir(tester, const IdentificarSalaPage());
      expect(leitor.lendo, isTrue);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(leitor.lendo, isFalse);
    });
  });

  group('Gravar tag da sala', () {
    testWidgets('grava sala:<código> na tag aproximada', (tester) async {
      await abrir(tester, const GravarTagPage());
      final gravar = find.widgetWithText(FilledButton, 'Gravar na tag');
      // Sem sala escolhida, o botão fica desligado.
      expect(tester.widget<FilledButton>(gravar).onPressed, isNull);

      await tester.tap(find.text('Sala 205 — Almoxarifado'));
      await tester.pump();
      await tester.tap(gravar);
      await tester.pump();

      expect(leitor.aguardandoTagParaGravar, isTrue);
      expect(
        find.text('Aproxime a tag para gravar Sala 205 — Almoxarifado'),
        findsOneWidget,
      );

      await aproximar(tester, null);

      expect(leitor.textosGravados, ['sala:205']);
      expect(find.text('Tag gravada: sala:205'), findsOneWidget);
      expect(find.text('UID 04:A1:B2:C3:D4:E5:F6'), findsOneWidget);
    });

    testWidgets('mostra a falha da gravação', (tester) async {
      leitor.proximaFalhaDeGravacao = FalhaGravacao.tagPerdida;
      await abrir(tester, const GravarTagPage());

      await tester.tap(find.text('Sala 101 — Escritório'));
      await tester.pump();
      await tester.tap(find.text('Gravar na tag'));
      await tester.pump();
      await aproximar(tester, null);

      expect(find.textContaining('A tag saiu do campo'), findsOneWidget);
      expect(leitor.textosGravados, isEmpty);
    });

    testWidgets('cancelar volta ao início sem erro', (tester) async {
      await abrir(tester, const GravarTagPage());

      await tester.tap(find.text('Sala 101 — Escritório'));
      await tester.pump();
      await tester.tap(find.text('Gravar na tag'));
      await tester.pump();
      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      await tester.pump();

      expect(leitor.aguardandoTagParaGravar, isFalse);
      expect(find.text('Gravar na tag'), findsOneWidget);
      expect(find.textContaining('cancelada'), findsNothing);
    });

    testWidgets('sair da tela cancela a gravação pendente', (tester) async {
      await abrir(tester, const GravarTagPage());
      await tester.tap(find.text('Sala 101 — Escritório'));
      await tester.pump();
      await tester.tap(find.text('Gravar na tag'));
      await tester.pump();
      expect(leitor.aguardandoTagParaGravar, isTrue);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(leitor.aguardandoTagParaGravar, isFalse);
    });
  });

  test('todas as salas de exemplo têm código válido para a tag', () {
    for (final sala in salasDeExemplo) {
      expect(TagDaSala.criar(sala.codigo).ehSucesso, isTrue, reason: sala.nome);
    }
    final codigos = salasDeExemplo.map((s) => s.codigo);
    expect(codigos.toSet(), hasLength(codigos.length), reason: 'repetidos');
  });
}
