import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_notifier.dart';
import 'package:inventario_rfid_app/src/features/conferencia/conferencia_page.dart';
import 'package:inventario_rfid_app/src/features/inicio/inicio_page.dart';
import 'package:inventario_rfid_app/src/features/qrcode/identificar_sala_por_qr_page.dart';
import 'package:inventario_rfid_app/src/infra/camera_nativa.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio/offline.dart';

/// Leitor controlado pelo teste, sem timer (o `SimuladorDeLeitor` usa um).
final class _CameraFake implements LeitorDeTags {
  final _controller = StreamController<List<LeituraDeTag>>.broadcast();
  bool lendo = false;

  void ler(String codigo) => _controller.add([
    LeituraDeTag(
      codigo: codigo,
      origem: OrigemDaTag.codigoDeBarras,
      dataHora: DateTime(2026, 11, 29),
    ),
  ]);

  @override
  Stream<List<LeituraDeTag>> get lotes => _controller.stream;

  @override
  Future<void> iniciar() async => lendo = true;

  @override
  Future<void> parar() async => lendo = false;
}

final class _PermissaoFake implements PermissaoDaCamera {
  _PermissaoFake(this.permitida);

  final bool permitida;

  @override
  Future<bool> garantir() async => permitida;
}

const _previewFalso = ColoredBox(key: Key('preview'), color: Colors.black);

void main() {
  late _CameraFake camera;

  List<Override> sobrescritas({bool permitida = true}) => [
    leitorDaCameraProvider.overrideWithValue(camera),
    previewDaCameraProvider.overrideWithValue(_previewFalso),
    permissaoDaCameraProvider.overrideWithValue(_PermissaoFake(permitida)),
    estadoNfcProvider.overrideWith((ref) async => EstadoNfc.ligado),
    ...sobrescritasOffline(),
  ];

  setUp(() => camera = _CameraFake());

  testWidgets('conferência pela câmera mostra o preview e conta os códigos', (
    tester,
  ) async {
    final container = ProviderContainer(overrides: sobrescritas());
    addTearDown(container.dispose);
    container.read(fonteDeItensProvider.notifier).escolher(FonteDeItens.camera);
    final sala = salasDeExemplo.first;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: ConferenciaPage(sala: sala)),
      ),
    );
    expect(find.byKey(const Key('preview')), findsOneWidget);

    await tester.tap(find.text('Iniciar leitura'));
    await tester.pump();
    expect(camera.lendo, isTrue);

    camera
      ..ler(sala.esperados.first)
      ..ler('PATRIMONIO-DE-OUTRA-SALA');
    await tester.pump();

    expect(find.text('1/${sala.esperados.length}'), findsOneWidget);
    expect(find.text('Sobrando (de outra sala) (1)'), findsOneWidget);
  });

  testWidgets('o QR Code "sala:101" abre a conferência da sala 101', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: sobrescritas(),
        child: const MaterialApp(home: IdentificarSalaPorQrPage()),
      ),
    );
    expect(camera.lendo, isTrue);

    camera.ler('https://exemplo.com');
    await tester.pump();
    expect(find.textContaining('não é de uma sala'), findsOneWidget);

    camera.ler('sala:101');
    await tester.pumpAndSettle();
    expect(find.byType(ConferenciaPage), findsOneWidget);
    expect(find.text(salasDeExemplo.first.nome), findsOneWidget);
  });

  testWidgets('sem permissão, a tela da câmera não abre', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: sobrescritas(permitida: false),
        child: const MaterialApp(home: InicioPage()),
      ),
    );

    await tester.tap(find.text('Identificar sala por QR Code'));
    await tester.pumpAndSettle();

    expect(find.byType(IdentificarSalaPorQrPage), findsNothing);
    expect(find.textContaining('Sem a permissão de câmera'), findsOneWidget);
  });
}
