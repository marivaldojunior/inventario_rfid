import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';
import 'package:material_ui/material_ui.dart';

import '../../infra/camera_nativa.dart';
import '../../infra/leitor_datawedge.dart';
import '../../providers.dart';
import '../sincronizacao/sincronizacao_notifier.dart';

/// Sala com a lista de itens esperados.
///
/// Os dados são de exemplo. A Fase 4 salva as **conferências** no banco
/// local; o cadastro das salas vem do servidor numa fase futura.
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
    required this.id,
    required this.sala,
    required this.resultado,
    required this.totalDeLeituras,
    required this.leiturasRepetidas,
    required this.lendo,
  });

  /// Id da conferência no banco local.
  final String id;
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

/// A conferência aberta: o leitor, a sessão e a gravação no banco local.
///
/// Fase 4 (offline): a conferência vai para o banco desde o início, em
/// andamento. Se o app fechar (o operador, o Android ou a bateria), a tela
/// inicial oferece "retomar" na próxima abertura.
class ConferenciaNotifier extends Notifier<EstadoConferencia?> {
  /// Intervalo mínimo entre 2 gravações durante a leitura.
  ///
  /// O RFID entrega um lote a cada 150 ms (ADR 0003). Gravar cada lote
  /// ocuparia o banco sem ganho. Com 1 s, um app morto perde no máximo o
  /// último segundo de leituras. A gravação também roda ao parar, ao
  /// concluir e quando o app sai da frente (`onHide`).
  static const intervaloDeGravacao = Duration(seconds: 1);

  SessaoDeConferencia? _sessao;
  RegistroDeConferencia? _base;
  LeitorDeTags? _leitor;
  StreamSubscription<List<LeituraDeTag>>? _assinatura;
  DateTime? _ultimaGravacao;

  @override
  EstadoConferencia? build() {
    // `onHide`: o app saiu da frente. Depois disso, o Android pode matar o
    // processo sem aviso, então é a última chance segura de gravar.
    final ciclo = AppLifecycleListener(onHide: () => unawaited(_gravar()));
    ref.onDispose(() {
      ciclo.dispose();
      unawaited(_encerrar());
    });
    return null;
  }

  RepositorioDeConferencias get _repositorio => ref.read(repositorioProvider);

  DateTime _agora() => ref.read(relogioProvider)();

  /// Abre uma conferência nova da [sala] e começa a ler.
  Future<void> iniciar(Sala sala) async {
    await _encerrar();
    final base = RegistroDeConferencia(
      id: ref.read(geradorDeIdProvider)(),
      codigoDaSala: sala.codigo,
      nomeDaSala: sala.nome,
      inicio: _agora(),
      esperados: sala.esperados,
      leituras: const [],
    );
    _abrir(
      sala,
      base,
      SessaoDeConferencia(sala: sala.nome, esperados: sala.esperados),
      lendo: true,
    );
    final leitor = _leitor!;
    await _gravar();
    await leitor.iniciar();
  }

  /// Abre de novo uma conferência salva em andamento, parada. O operador
  /// toca em "Continuar" para voltar a ler.
  ///
  /// Devolve a sala para abrir a `ConferenciaPage`. Se a conferência já está
  /// aberta (o operador só saiu da tela), nada muda, e a sala é a mesma da
  /// tela aberta antes.
  Future<Sala> retomar(RegistroDeConferencia salva) async {
    if (state case final atual? when atual.id == salva.id) return atual.sala;
    // A sala vem da conferência salva (nome e esperados do dia da leitura).
    // Da lista atual, só vêm as tags do simulador.
    final conhecida = salaPorCodigo(
      ref.read(salasProvider),
      salva.codigoDaSala,
    );
    final sala = Sala(
      codigo: salva.codigoDaSala,
      nome: salva.nomeDaSala,
      esperados: salva.esperados,
      presentesNaSimulacao: conhecida?.presentesNaSimulacao ?? const [],
    );
    await _encerrar();
    _abrir(
      sala,
      salva,
      SessaoDeConferencia.retomada(
        sala: sala.nome,
        esperados: salva.esperados,
        leituras: salva.leituras,
      ),
      lendo: false,
    );
    return sala;
  }

  /// Para o leitor e grava. O resultado continua na tela para o operador
  /// conferir.
  Future<void> parar() async {
    final atual = state;
    await _leitor?.parar();
    if (atual != null && _sessao != null) {
      state = _retrato(atual.sala, lendo: false);
    }
    await _gravar();
  }

  /// Continua a leitura na mesma sessão (depois de [parar] ou de
  /// [retomar]).
  Future<void> continuar() async {
    final atual = state;
    final leitor = _leitor;
    if (atual == null || leitor == null) return;
    state = _retrato(atual.sala, lendo: true);
    await leitor.iniciar();
  }

  /// Conclui a conferência: grava com a hora de fim, coloca na fila de envio
  /// e pede uma sincronização. Devolve o registro concluído.
  Future<RegistroDeConferencia?> concluir() async {
    await _leitor?.parar();
    final registro = _registroAtual();
    if (registro == null) return null;
    // Fecha a sessão antes de gravar. Sem isso, um `onHide` no meio da
    // gravação gravaria a versão "em andamento" por cima da concluída.
    await _encerrar();
    final concluida = registro.concluir(_agora());
    await _repositorio.concluir(
      concluida,
      ItemDaFila.novo(
        conferenciaId: concluida.id,
        chaveDeIdempotencia: ref.read(geradorDeIdProvider)(),
        agora: _agora(),
      ),
    );
    if (!ref.mounted) return concluida;
    state = null;
    unawaited(ref.read(sincronizacaoProvider.notifier).sincronizar());
    return concluida;
  }

  /// Apaga uma conferência em andamento. Se ela está aberta, fecha.
  Future<void> descartar(String id) async {
    if (state?.id == id) {
      await _encerrar();
      if (ref.mounted) state = null;
    }
    await _repositorio.descartar(id);
  }

  void _abrir(
    Sala sala,
    RegistroDeConferencia base,
    SessaoDeConferencia sessao, {
    required bool lendo,
  }) {
    final leitor = ref.read(fabricaDeLeitorProvider)(
      sala,
      ref.read(fonteDeItensProvider),
    );
    _base = base;
    _sessao = sessao;
    _leitor = leitor;
    _ultimaGravacao = null;
    _assinatura = leitor.lotes.listen((lote) {
      sessao.registrar(lote);
      state = _retrato(sala, lendo: true);
      _gravarSeJaPassouOIntervalo();
    });
    state = _retrato(sala, lendo: lendo);
  }

  // Sem `Timer`: a gravação acontece no próximo lote depois do intervalo. As
  // leituras do fim ficam para o `parar`, o `concluir` ou o `onHide`.
  void _gravarSeJaPassouOIntervalo() {
    final ultima = _ultimaGravacao;
    if (ultima != null && _agora().difference(ultima) < intervaloDeGravacao) {
      return;
    }
    unawaited(_gravar());
  }

  Future<void> _gravar() async {
    final registro = _registroAtual();
    if (registro == null) return;
    _ultimaGravacao = _agora();
    await _repositorio.salvarEmAndamento(registro);
  }

  RegistroDeConferencia? _registroAtual() {
    final base = _base;
    final sessao = _sessao;
    if (base == null || sessao == null) return null;
    return RegistroDeConferencia(
      id: base.id,
      codigoDaSala: base.codigoDaSala,
      nomeDaSala: base.nomeDaSala,
      operador: base.operador,
      inicio: base.inicio,
      esperados: base.esperados,
      leituras: sessao.leituras,
    );
  }

  Future<void> _encerrar() async {
    final assinatura = _assinatura;
    final leitor = _leitor;
    _assinatura = null;
    _leitor = null;
    _sessao = null;
    _base = null;
    // Sem `await` no `cancel`: não há nada para esperar (quem desliga o
    // leitor é o `parar`). Armadilha: o `cancel` de um stream broadcast sem
    // `onCancel` devolve um Future da zona raiz. Num teste de widget
    // (FakeAsync), esperar por esse Future trava o teste.
    unawaited(assinatura?.cancel());
    await leitor?.parar();
  }

  EstadoConferencia _retrato(Sala sala, {required bool lendo}) {
    final sessao = _sessao!;
    return EstadoConferencia(
      id: _base!.id,
      sala: sala,
      resultado: sessao.resultado,
      totalDeLeituras: sessao.totalDeLeituras,
      leiturasRepetidas: sessao.leiturasRepetidas,
      lendo: lendo,
    );
  }
}
