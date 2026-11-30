import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';

/// O estado do worker de sincronização, para as telas.
final class EstadoDaSincronizacao {
  const EstadoDaSincronizacao({
    this.sincronizando = false,
    this.temRede = true,
    this.ultimo,
    this.erro,
  });

  final bool sincronizando;
  final bool temRede;

  /// O relatório da última rodada.
  final RelatorioDaSincronizacao? ultimo;

  /// Um erro inesperado da última rodada (do banco, por exemplo).
  final Object? erro;

  EstadoDaSincronizacao copyWith({bool? sincronizando, bool? temRede}) =>
      EstadoDaSincronizacao(
        sincronizando: sincronizando ?? this.sincronizando,
        temRede: temRede ?? this.temRede,
        ultimo: ultimo,
        erro: erro,
      );
}

/// O worker de sincronização em **primeiro plano**: roda enquanto o app
/// está aberto (ADR 0004).
///
/// Ele chama o `Sincronizador` do `_core` em 4 momentos:
///
/// 1. Ao abrir o app (itens que ficaram de antes).
/// 2. Quando a rede volta (`MonitorDeRede`).
/// 3. Na hora da próxima tentativa do backoff (um `Timer`).
/// 4. Quando o app volta para a frente, e pelo botão "sincronizar agora".
///
/// Sem rede, os gatilhos automáticos não rodam: uma tentativa sem rede
/// falharia e gastaria uma das tentativas do limite. O botão roda sempre,
/// porque o sinal de rede pode estar errado (veja `MonitorDeRede`).
///
/// Armadilhas do primeiro plano:
/// - Com o app em segundo plano, o Android pode congelar o processo e, no
///   Doze, adia o acesso à rede. O `Timer` do backoff pode disparar tarde.
///   Por isso, o worker roda de novo no `onResume`.
/// - Um processo morto não envia nada até o app abrir de novo. Esse é o
///   trade-off de deixar o `workmanager` fora desta fase (ADR 0004).
class SincronizacaoNotifier extends Notifier<EstadoDaSincronizacao> {
  Timer? _proxima;

  @override
  EstadoDaSincronizacao build() {
    final monitor = ref.watch(monitorDeRedeProvider);
    final assinatura = monitor.mudancas.listen((temRede) {
      if (!ref.mounted) return;
      state = state.copyWith(temRede: temRede);
      if (temRede) unawaited(sincronizar());
    });
    final ciclo = AppLifecycleListener(
      onResume: () {
        if (ref.mounted && state.temRede) unawaited(sincronizar());
      },
    );
    ref.onDispose(() {
      unawaited(assinatura.cancel());
      ciclo.dispose();
      _proxima?.cancel();
    });

    unawaited(
      monitor.temRede().then((temRede) {
        if (!ref.mounted) return;
        state = state.copyWith(temRede: temRede);
        if (temRede) unawaited(sincronizar());
      }),
    );
    return const EstadoDaSincronizacao();
  }

  /// Roda uma rodada. Com [forcar] (o botão), ignora o backoff e reenvia os
  /// itens que falharam.
  Future<RelatorioDaSincronizacao?> sincronizar({bool forcar = false}) async {
    _proxima?.cancel();
    state = state.copyWith(sincronizando: true);
    final sincronizador = ref.read(sincronizadorProvider);
    try {
      final relatorio = await sincronizador.sincronizar(forcar: forcar);
      if (!ref.mounted) return relatorio;
      state = EstadoDaSincronizacao(temRede: state.temRede, ultimo: relatorio);
      _agendar(relatorio.proximaTentativaEm);
      return relatorio;
    } catch (e) {
      if (ref.mounted) {
        state = EstadoDaSincronizacao(temRede: state.temRede, erro: e);
      }
      return null;
    }
  }

  void _agendar(DateTime? quando) {
    if (quando == null) return;
    final espera = quando.difference(ref.read(relogioProvider)());
    _proxima = Timer(espera.isNegative ? Duration.zero : espera, () {
      if (ref.mounted && state.temRede) unawaited(sincronizar());
    });
  }
}

/// O worker. O `App` escuta este provider para ele rodar desde a abertura.
final sincronizacaoProvider =
    NotifierProvider<SincronizacaoNotifier, EstadoDaSincronizacao>(
      SincronizacaoNotifier.new,
    );
