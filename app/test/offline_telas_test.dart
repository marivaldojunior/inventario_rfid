import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_notifier.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_page.dart';
import 'package:inventario_rfid_app/src/features/conferencias_salvas/conferencias_salvas_page.dart';
import 'package:inventario_rfid_app/src/features/conferencias_salvas/detalhe_da_conferencia_page.dart';
import 'package:inventario_rfid_app/src/features/inicio/inicio_page.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio/offline.dart';

/// Leitor controlado pelo teste, sem timer.
final class _LeitorFake implements LeitorDeTags {
  final _lotes = StreamController<List<LeituraDeTag>>.broadcast();
  bool lendo = false;

  void ler(List<String> codigos) => _lotes.add([
    for (final c in codigos)
      LeituraDeTag(
        codigo: c,
        origem: OrigemDaTag.rfid,
        dataHora: DateTime.utc(2026, 11, 30, 9),
      ),
  ]);

  @override
  Stream<List<LeituraDeTag>> get lotes => _lotes.stream;

  @override
  Future<void> iniciar() async => lendo = true;

  @override
  Future<void> parar() async => lendo = false;
}

void main() {
  final sala = salasDeExemplo.first; // Sala 101: 12 itens esperados.
  final [a, b, ...] = sala.esperados.toList();
  final t0 = DateTime.utc(2026, 11, 30, 9);

  late RepositorioDeConferenciasEmMemoria repositorio;
  late ServidorDeConferenciasFake servidor;
  late _LeitorFake leitor;

  RegistroDeConferencia emAndamento() => RegistroDeConferencia(
    id: 'andamento',
    codigoDaSala: sala.codigo,
    nomeDaSala: sala.nome,
    inicio: t0,
    esperados: sala.esperados,
    leituras: [
      LeituraRegistrada(
        codigo: a,
        origem: OrigemDaTag.rfid,
        primeiraLeitura: t0,
        rssi: -45,
        vezes: 3,
      ),
      LeituraRegistrada(
        codigo: 'DE-OUTRA-SALA',
        origem: OrigemDaTag.codigoDeBarras,
        primeiraLeitura: t0,
      ),
    ],
  );

  Future<void> concluida(
    String id, {
    required ItemDaFila Function(ItemDaFila) envio,
  }) => repositorio.concluir(
    RegistroDeConferencia(
      id: id,
      codigoDaSala: '205',
      nomeDaSala: 'Sala 205 — $id',
      inicio: t0.subtract(const Duration(days: 1)),
      fim: t0.subtract(const Duration(hours: 23)),
      esperados: {a},
      leituras: [
        LeituraRegistrada(
          codigo: a,
          origem: OrigemDaTag.nfc,
          primeiraLeitura: t0,
        ),
      ],
    ),
    envio(
      ItemDaFila.novo(
        conferenciaId: id,
        chaveDeIdempotencia: 'chave-$id',
        agora: t0,
      ),
    ),
  );

  Future<void> abrir(WidgetTester tester, Widget tela) async {
    // Tela alta: o cartão de retomada, os botões e a lista cabem sem rolar.
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...sobrescritasOffline(repositorio: repositorio, servidor: servidor),
          fabricaDeLeitorProvider.overrideWithValue((_, _) => leitor),
          estadoNfcProvider.overrideWith((ref) async => EstadoNfc.ligado),
          geradorDeIdProvider.overrideWithValue(_ids()),
        ],
        child: MaterialApp(home: tela),
      ),
    );
    await tester.pump();
  }

  setUp(() {
    repositorio = RepositorioDeConferenciasEmMemoria();
    servidor = ServidorDeConferenciasFake();
    leitor = _LeitorFake();
  });

  group('retomada', () {
    testWidgets(
      'a tela inicial oferece retomar, e a conferência volta parada',
      (tester) async {
        await repositorio.salvarEmAndamento(emAndamento());
        await abrir(tester, const InicioPage());

        expect(find.text('Conferência em andamento'), findsOneWidget);
        await tester.tap(find.text('Retomar'));
        await tester.pumpAndSettle();

        expect(find.byType(ConferenciaPage), findsOneWidget);
        expect(find.text('Continuar'), findsOneWidget);
        expect(find.text('1/12'), findsOneWidget);
        expect(find.text('4 (2)'), findsOneWidget); // 4 leituras, 2 repetidas.
        expect(leitor.lendo, isFalse);

        // As leituras novas somam às salvas e vão para o banco.
        await tester.tap(find.text('Continuar'));
        await tester.pump();
        leitor.ler([a, b]);
        await tester.pump();
        expect(find.text('2/12'), findsOneWidget);
        await tester.tap(find.text('Parar'));
        await tester.pump();

        final salva = (await repositorio.buscar('andamento'))!;
        expect(salva.leituras.map((l) => l.codigo), [a, 'DE-OUTRA-SALA', b]);
        expect(salva.totalDeLeituras, 6);
      },
    );

    testWidgets('descartar pede confirmação e apaga', (tester) async {
      await repositorio.salvarEmAndamento(emAndamento());
      await abrir(tester, const InicioPage());

      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(find.text('Descartar a conferência?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Descartar').last);
      await tester.pumpAndSettle();

      expect(find.text('Conferência em andamento'), findsNothing);
      expect(await repositorio.buscar('andamento'), isNull);
    });
  });

  testWidgets('iniciar salva em andamento; concluir enfileira e envia', (
    tester,
  ) async {
    await abrir(tester, ConferenciaPage(sala: sala));

    await tester.tap(find.text('Iniciar leitura'));
    await tester.pump();
    expect(await repositorio.ultimaEmAndamento(), isNotNull);

    leitor.ler([a, a, 'DE-OUTRA-SALA']);
    await tester.pump();
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(
      find.text('Conferência salva. O envio está na fila.'),
      findsOneWidget,
    );
    expect(await repositorio.ultimaEmAndamento(), isNull);
    final [salva] = await repositorio.observar().first;
    expect(salva.conferencia.estado, EstadoDaConferencia.concluida);
    expect(salva.conferencia.totalDeLeituras, 3);
    // A chave de idempotência é diferente do id da conferência.
    expect(salva.envio!.chaveDeIdempotencia, isNot(salva.conferencia.id));
    // O concluir pede uma sincronização: o servidor falso já recebeu.
    expect(salva.envio!.estado, EstadoDoEnvio.enviado);
    expect(servidor.recebidas.values.single.leituras, hasLength(2));
  });

  group('conferências salvas', () {
    testWidgets('mostram o estado do envio e o botão sincroniza', (
      tester,
    ) async {
      await repositorio.salvarEmAndamento(emAndamento());
      await concluida(
        'falhou',
        envio: (i) => i.iniciarEnvio().falhaPermanente('HTTP 422'),
      );
      await concluida('enviada', envio: (i) => i.iniciarEnvio().aceito());
      // A rede está desligada: o worker não envia sozinho ao abrir a tela.
      final rede = MonitorDeRedeFake(atual: false);
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: sobrescritasOffline(
            repositorio: repositorio,
            servidor: servidor,
            rede: rede,
          ),
          child: const MaterialApp(home: ConferenciasSalvasPage()),
        ),
      );
      await tester.pump();

      expect(find.text('Sem rede'), findsOneWidget);
      expect(find.text('Em andamento'), findsOneWidget);
      expect(find.text('Falhou'), findsOneWidget);
      expect(find.text('Enviada'), findsOneWidget);

      await tester.tap(find.text('Sincronizar agora'));
      await tester.pumpAndSettle();

      expect(find.text('Falhou'), findsNothing);
      expect(find.text('Enviada'), findsNWidgets(2));
      expect(
        find.text('Enviadas: 1. Na fila: 0. Falharam: 0.'),
        findsOneWidget,
      );
      // A conferência em andamento não vai para o servidor.
      expect(servidor.recebidas.keys, ['chave-falhou']);
    });

    testWidgets('sem conferências, mostra o aviso', (tester) async {
      await abrir(tester, const ConferenciasSalvasPage());
      expect(find.text('Nenhuma conferência salva.'), findsOneWidget);
    });

    testWidgets('o detalhe mostra a origem das leituras e o envio', (
      tester,
    ) async {
      await concluida(
        'falhou',
        envio: (i) => i.iniciarEnvio().falhaPermanente('HTTP 422 (simulado)'),
      );
      await abrir(tester, const DetalheDaConferenciaPage(id: 'falhou'));

      expect(find.text('Sala 205 — falhou'), findsOneWidget);
      expect(find.text('Falhou'), findsOneWidget);
      expect(find.textContaining('HTTP 422'), findsOneWidget);
      expect(find.textContaining('chave-falhou'), findsOneWidget);
      expect(find.text('Retomar'), findsNothing);

      await tester.tap(find.text('Lidos (1)'));
      await tester.pumpAndSettle();
      expect(find.text(a), findsOneWidget);
      expect(find.textContaining('NFC'), findsOneWidget);
    });

    testWidgets('o detalhe de uma conferência em andamento oferece retomar', (
      tester,
    ) async {
      await repositorio.salvarEmAndamento(emAndamento());
      await abrir(tester, const DetalheDaConferenciaPage(id: 'andamento'));

      expect(find.textContaining('Concluir'), findsOneWidget);
      await tester.tap(find.text('Retomar'));
      await tester.pumpAndSettle();

      expect(find.byType(ConferenciaPage), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
    });
  });
}

/// Ids previsíveis: "id-1", "id-2"...
String Function() _ids() {
  var n = 0;
  return () => 'id-${++n}';
}
