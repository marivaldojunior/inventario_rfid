import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'ambiente.dart';
import 'infra/banco/banco_local.dart';
import 'infra/leitor_nfc_nativo.dart';
import 'infra/monitor_de_rede.dart';
import 'infra/repositorio_drift.dart';
import 'infra/servidor_http.dart';

/// Ambiente do build (flavor). Nos testes, troque com `overrideWithValue`.
final ambienteProvider = Provider<Ambiente>((ref) => Ambiente.atual);

/// Leitor de NFC. Nos testes, use o `LeitorNfcFake`.
final leitorNfcProvider = Provider<LeitorNfc>((ref) => LeitorNfcNativo());

/// Estado atual do NFC.
final estadoNfcProvider = FutureProvider<EstadoNfc>(
  (ref) => ref.watch(leitorNfcProvider).estado(),
);

/// Relógio do app. Nos testes, troque por uma hora fixa.
final relogioProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Gera os ids das conferências e as chaves de idempotência.
final geradorDeIdProvider = Provider<String Function()>((ref) => gerarUuidV4);

/// O banco local. Uma instância para o app inteiro: cada instância abre
/// outra conexão e outro isolate.
final bancoProvider = Provider<BancoLocal>((ref) {
  final banco = BancoLocal.doAparelho();
  ref.onDispose(banco.close);
  return banco;
});

/// Conferências e fila de envio. Nos testes de widget, use o
/// `RepositorioDeConferenciasEmMemoria`.
final repositorioProvider = Provider<RepositorioDeConferencias>(
  (ref) => RepositorioDeConferenciasDrift(ref.watch(bancoProvider)),
);

/// O servidor das conferências, conforme o ambiente: o falso no `dev` e o
/// HTTP no `prod`.
final servidorProvider = Provider<ServidorDeConferencias>((ref) {
  final ambiente = ref.watch(ambienteProvider);
  if (ambiente.servidorFalso case final falso?) {
    return ServidorDeConferenciasFake(
      latencia: falso.latencia,
      chanceDeFalha: falso.chanceDeFalha,
      chanceDeTimeout: falso.chanceDeTimeout,
      chanceDeRespostaPerdida: falso.chanceDeRespostaPerdida,
    );
  }
  final http = ServidorDeConferenciasHttp(
    urlBase: Uri.parse(ambiente.urlDoServidor),
  );
  ref.onDispose(http.fechar);
  return http;
});

/// Avisa as mudanças de rede. Nos testes, use um fake com um stream.
final monitorDeRedeProvider = Provider<MonitorDeRede>(
  (ref) => MonitorDeRedeConnectivity(),
);

/// Envia a fila ao servidor. O worker (`sincronizacaoProvider`) decide
/// quando.
final sincronizadorProvider = Provider<Sincronizador>(
  (ref) => Sincronizador(
    repositorio: ref.watch(repositorioProvider),
    servidor: ref.watch(servidorProvider),
    agora: ref.watch(relogioProvider),
    // 10 s: o servidor falso "trava" de propósito, e o operador vê a falha
    // na tela sem esperar muito. Um backend real com um celular em 3G pode
    // precisar de mais.
    tempoLimite: const Duration(seconds: 10),
  ),
);

/// Todas as conferências salvas, com o estado do envio.
final conferenciasSalvasProvider = StreamProvider<List<ConferenciaSalva>>(
  (ref) => ref.watch(repositorioProvider).observar(),
);

/// Uma conferência salva, para a tela de detalhe.
final conferenciaSalvaProvider =
    StreamProvider.family<ConferenciaSalva?, String>(
      (ref, id) => ref.watch(repositorioProvider).observarUma(id),
    );
