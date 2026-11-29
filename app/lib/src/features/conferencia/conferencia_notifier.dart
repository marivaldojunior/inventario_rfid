import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';
import 'package:material_ui/material_ui.dart';

import '../../infra/camera_nativa.dart';
import '../../infra/leitor_datawedge.dart';

/// Sala com a lista de itens esperados.
///
/// Os dados são de exemplo. A Fase 4 (offline) troca esta lista pelo banco
/// local.
final class Sala {
  const Sala({
    required this.codigo,
    required this.nome,
    required this.esperados,
    required this.presentesNaSimulacao,
  });

  /// Código gravado na tag NFC da porta (`sala:<codigo>`). Precisa ser um
  /// código válido para `TagDaSala.criar`.
  final String codigo;

  final String nome;
  final Set<String> esperados;

  /// Tags que o simulador "encontra" na sala. A diferença com [esperados]
  /// gera itens faltando e sobrando, para a tela ter o que mostrar.
  final List<String> presentesNaSimulacao;
}

/// EPC de exemplo com 24 dígitos hexadecimais (96 bits), o tamanho mais comum
/// em tags RFID UHF.
String epc(int numero) =>
    'E2801170000002${numero.toRadixString(16).toUpperCase().padLeft(10, '0')}';

final salasDeExemplo = [
  Sala(
    codigo: '101',
    nome: 'Sala 101 — Escritório',
    esperados: {for (var i = 1; i <= 12; i++) epc(i)},
    // 2 itens faltando (11 e 12) e 1 item de outra sala (205).
    presentesNaSimulacao: [for (var i = 1; i <= 10; i++) epc(i), epc(205)],
  ),
  Sala(
    codigo: '205',
    nome: 'Sala 205 — Almoxarifado',
    esperados: {for (var i = 200; i <= 229; i++) epc(i)},
    presentesNaSimulacao: [for (var i = 200; i <= 229; i++) epc(i)],
  ),
];

/// Salas conhecidas pelo app. Nos testes, troque com `overrideWithValue`.
final salasProvider = Provider<List<Sala>>((ref) => salasDeExemplo);

/// Procura a sala pelo código lido da tag NFC.
Sala? salaPorCodigo(List<Sala> salas, String codigo) {
  for (final sala in salas) {
    if (sala.codigo == codigo) return sala;
  }
  return null;
}

/// De onde vêm as leituras dos itens na conferência.
enum FonteDeItens {
  /// Simulador RFID (Fase 1): leituras em lote, com repetições.
  simuladorRfid,

  /// Câmera: códigos de barras e QR Codes das etiquetas de patrimônio.
  camera,

  /// Coletor Zebra com o DataWedge (Fase 3): RFID UHF em massa e o scanner
  /// de código de barras do aparelho.
  dataWedge,
}

/// Fonte escolhida na tela inicial.
final fonteDeItensProvider =
    NotifierProvider<FonteDeItensNotifier, FonteDeItens>(
      FonteDeItensNotifier.new,
    );

class FonteDeItensNotifier extends Notifier<FonteDeItens> {
  @override
  FonteDeItens build() => FonteDeItens.simuladorRfid;

  void escolher(FonteDeItens fonte) => state = fonte;
}

/// Leitor de códigos pela câmera. Nos testes, troque por um `SimuladorDeLeitor`.
final leitorDaCameraProvider = Provider<LeitorDeTags>(
  (ref) => LeitorDeTagsDaCamera(),
);

/// Leitor do coletor Zebra. Nos testes, troque por um fake ou por um
/// `LeitorDeTagsDataWedge` com uma `PlataformaNativa` falsa.
final leitorDataWedgeProvider = Provider<LeitorDeTags>(
  (ref) => LeitorDeTagsDataWedge(),
);

/// Se o aparelho tem o DataWedge. A resposta não muda enquanto o app roda,
/// então o provider guarda o valor. Nos testes, troque com `overrideWith`.
final dataWedgeDisponivelProvider = FutureProvider<bool>(
  (ref) => dataWedgeDisponivel(),
);

/// Preview da câmera. Nos testes, troque por um widget simples: o
/// `AndroidView` real não roda no ambiente de teste do Flutter.
final previewDaCameraProvider = Provider<Widget>(
  (ref) => const CameraPreviewNativa(),
);

/// Garante a permissão de câmera. Nos testes, troque por um fake.
final permissaoDaCameraProvider = Provider<PermissaoDaCamera>(
  (ref) => PermissaoDaCameraNativa(),
);

/// Cria o leitor de tags de uma sala, conforme a fonte escolhida.
///
/// A conferência não sabe de onde vêm as leituras: ela só conhece a
/// interface `LeitorDeTags` do `_core`. A Fase 3 adicionou o coletor Zebra
/// aqui, sem mudar o notifier.
final fabricaDeLeitorProvider =
    Provider<LeitorDeTags Function(Sala sala, FonteDeItens fonte)>(
      (ref) =>
          (sala, fonte) => switch (fonte) {
            FonteDeItens.simuladorRfid => SimuladorDeLeitor(
              presentes: sala.presentesNaSimulacao,
            ),
            FonteDeItens.camera => ref.read(leitorDaCameraProvider),
            FonteDeItens.dataWedge => ref.read(leitorDataWedgeProvider),
          },
    );

/// Retrato imutável da conferência para a UI.
final class EstadoConferencia {
  const EstadoConferencia({
    required this.sala,
    required this.resultado,
    required this.totalDeLeituras,
    required this.leiturasRepetidas,
    required this.lendo,
  });

  final Sala sala;
  final ResultadoConferencia resultado;
  final int totalDeLeituras;
  final int leiturasRepetidas;
  final bool lendo;
}

final conferenciaProvider =
    NotifierProvider<ConferenciaNotifier, EstadoConferencia?>(
      ConferenciaNotifier.new,
    );

class ConferenciaNotifier extends Notifier<EstadoConferencia?> {
  SessaoDeConferencia? _sessao;
  LeitorDeTags? _leitor;
  StreamSubscription<List<LeituraDeTag>>? _assinatura;

  @override
  EstadoConferencia? build() {
    ref.onDispose(_encerrar);
    return null;
  }

  /// Abre uma conferência nova da [sala] e começa a ler.
  Future<void> iniciar(Sala sala) async {
    await _encerrar();
    final sessao = SessaoDeConferencia(
      sala: sala.nome,
      esperados: sala.esperados,
    );
    final leitor = ref.read(fabricaDeLeitorProvider)(
      sala,
      ref.read(fonteDeItensProvider),
    );
    _sessao = sessao;
    _leitor = leitor;
    _assinatura = leitor.lotes.listen((lote) {
      sessao.registrar(lote);
      state = _retrato(sala, lendo: true);
    });
    state = _retrato(sala, lendo: true);
    await leitor.iniciar();
  }

  /// Para o leitor. O resultado continua na tela para o operador conferir.
  Future<void> parar() async {
    final atual = state;
    await _leitor?.parar();
    if (atual != null) state = _retrato(atual.sala, lendo: false);
  }

  /// Continua a leitura na mesma sessão (depois de [parar]).
  Future<void> continuar() async {
    final atual = state;
    if (atual == null || _leitor == null) return;
    state = _retrato(atual.sala, lendo: true);
    await _leitor!.iniciar();
  }

  Future<void> _encerrar() async {
    await _assinatura?.cancel();
    await _leitor?.parar();
    _assinatura = null;
    _leitor = null;
    _sessao = null;
  }

  EstadoConferencia _retrato(Sala sala, {required bool lendo}) {
    final sessao = _sessao!;
    return EstadoConferencia(
      sala: sala,
      resultado: sessao.resultado,
      totalDeLeituras: sessao.totalDeLeituras,
      leiturasRepetidas: sessao.leiturasRepetidas,
      lendo: lendo,
    );
  }
}
