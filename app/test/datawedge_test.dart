import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_notifier.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_page.dart';
import 'package:inventario_rfid_app/src/features/inicio/inicio_page.dart';
import 'package:inventario_rfid_app/src/infra/leitor_datawedge.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio/offline.dart';

/// A ponte nativa falsa: o teste emite os lotes que o Kotlin emitiria. Os
/// métodos que o DataWedge não usa caem no `noSuchMethod`.
final class _PlataformaFake implements PlataformaNativa {
  final _lotes = StreamController<LoteDataWedgeMsg>.broadcast();
  var inicios = 0;
  var paradas = 0;

  void emitir(List<String?> dataStrings, {String source = 'rfid'}) =>
      _lotes.add(
        LoteDataWedgeMsg(
          leituras: [
            for (final d in dataStrings)
              LeituraDataWedgeMsg(
                source: source,
                dataString: d,
                decodeData: <Uint8List>[],
                timestampMs: 0,
              ),
          ],
        ),
      );

  @override
  Stream<LoteDataWedgeMsg> get lotesDataWedge => _lotes.stream;

  @override
  Future<void> iniciarLeituraDataWedge() async => inicios++;

  @override
  Future<void> pararLeituraDataWedge() async => paradas++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('LeitorDeTagsDataWedge', () {
    test(
      'converte, normaliza e descarta os lotes com a leitura parada',
      () async {
        final plataforma = _PlataformaFake();
        final leitor = LeitorDeTagsDataWedge(plataforma: plataforma);
        final recebidos = <List<LeituraDeTag>>[];
        final assinatura = leitor.lotes.listen(recebidos.add);

        // O stream entrega cada evento numa microtask: o teste espera a
        // entrega antes de mudar o estado do leitor.
        Future<void> entregar() => Future<void>.delayed(Duration.zero);

        // Gatilho físico antes de "Iniciar": não conta.
        plataforma.emitir(['E2801170']);
        await entregar();
        await leitor.iniciar();
        plataforma
          ..emitir(['e280 1170\nE2801171', 'E2801170'])
          ..emitir(['1234'], source: 'msr'); // Origem ignorada: sem lote.
        await entregar();
        await leitor.parar();
        plataforma.emitir(['E2801172']);
        await entregar();

        expect(recebidos, hasLength(1));
        expect(recebidos.single.map((l) => l.codigo), [
          'E2801170',
          'E2801171',
          'E2801170',
        ]);
        expect(plataforma.inicios, 1);
        expect(plataforma.paradas, 1);
        await assinatura.cancel();
      },
    );
  });

  group('fonte "Zebra" na tela inicial', () {
    late _PlataformaFake plataforma;

    List<Override> sobrescritas({required bool disponivel}) => [
      dataWedgeDisponivelProvider.overrideWith((ref) async => disponivel),
      leitorDataWedgeProvider.overrideWithValue(
        LeitorDeTagsDataWedge(plataforma: plataforma),
      ),
      estadoNfcProvider.overrideWith((ref) async => EstadoNfc.ligado),
      ...sobrescritasOffline(),
    ];

    setUp(() => plataforma = _PlataformaFake());

    testWidgets('sem DataWedge, mostra a mensagem e não abre a conferência', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: sobrescritas(disponivel: false),
          child: const MaterialApp(home: InicioPage()),
        ),
      );

      await tester.tap(find.text('Zebra'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('não tem o DataWedge'), findsOneWidget);

      await tester.tap(find.text(salasDeExemplo.first.nome));
      await tester.pumpAndSettle();

      expect(find.byType(ConferenciaPage), findsNothing);
      // A mensagem fica na tela e também aparece no SnackBar.
      expect(find.textContaining('não tem o DataWedge'), findsNWidgets(2));
    });

    testWidgets('com DataWedge, a conferência conta cada tag uma vez', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: sobrescritas(disponivel: true),
          child: const MaterialApp(home: InicioPage()),
        ),
      );
      await tester.tap(find.text('Zebra'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Coletor Zebra encontrado'), findsOneWidget);

      final sala = salasDeExemplo.first;
      await tester.tap(find.text(sala.nome));
      await tester.pumpAndSettle();
      expect(find.byType(ConferenciaPage), findsOneWidget);

      await tester.tap(find.text('Iniciar leitura'));
      await tester.pump();
      expect(plataforma.inicios, 1);

      final [a, b, ...] = sala.esperados.toList();
      // 2 Intents numa janela: 4 leituras, 2 tags (uma em minúsculas).
      plataforma.emitir(['$a\n${b.toLowerCase()}', '$a\n$b']);
      await tester.pump();

      expect(find.text('2/${sala.esperados.length}'), findsOneWidget);
      expect(find.text('4 (2)'), findsOneWidget);

      await tester.tap(find.text('Parar'));
      await tester.pump();
      expect(plataforma.paradas, 1);
    });
  });
}
