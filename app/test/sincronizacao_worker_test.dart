import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/features/sincronizacao/sincronizacao_notifier.dart';
import 'package:inventario_rfid_app/src/providers.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'apoio/offline.dart';

void main() {
  // O worker usa um `AppLifecycleListener`, que precisa do binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioDeConferenciasEmMemoria repositorio;
  late ServidorDeConferenciasFake servidor;
  late MonitorDeRedeFake rede;

  Future<void> concluida(String id) => repositorio.concluir(
    RegistroDeConferencia(
      id: id,
      codigoDaSala: '101',
      nomeDaSala: 'Sala 101',
      inicio: DateTime.utc(2026, 11, 30),
      fim: DateTime.utc(2026, 11, 30, 0, 5),
      esperados: const {},
      leituras: const [],
    ),
    ItemDaFila.novo(
      conferenciaId: id,
      chaveDeIdempotencia: 'k-$id',
      agora: DateTime.now(),
    ),
  );

  Future<EstadoDoEnvio> estado(String id) async =>
      (await repositorio.itensDaFila()).single.estado;

  /// Liga o worker, como o `App` faz com o `ref.listen`.
  ProviderContainer ligar({PoliticaDeReenvio? politica}) {
    final container = ProviderContainer(
      overrides: [
        ...sobrescritasOffline(
          repositorio: repositorio,
          servidor: servidor,
          rede: rede,
        ),
        if (politica != null)
          sincronizadorProvider.overrideWith(
            (ref) => Sincronizador(
              repositorio: repositorio,
              servidor: servidor,
              politica: politica,
            ),
          ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(sincronizacaoProvider, (_, _) {});
    return container;
  }

  /// Espera as tarefas assíncronas do worker (sem timers longos).
  Future<void> esperar([Duration tempo = Duration.zero]) =>
      Future<void>.delayed(tempo + const Duration(milliseconds: 20));

  setUp(() {
    repositorio = RepositorioDeConferenciasEmMemoria();
    servidor = ServidorDeConferenciasFake();
    rede = MonitorDeRedeFake();
  });

  test('ao abrir com rede, envia o que ficou na fila', () async {
    await concluida('c1');
    ligar();
    await esperar();

    expect(await estado('c1'), EstadoDoEnvio.enviado);
  });

  test('sem rede, espera; quando a rede volta, envia', () async {
    rede.atual = false;
    await concluida('c1');
    final container = ligar();
    await esperar();

    expect(servidor.chamadas, 0);
    expect(container.read(sincronizacaoProvider).temRede, isFalse);

    rede.mudar(temRede: true);
    await esperar();

    expect(await estado('c1'), EstadoDoEnvio.enviado);
    expect(container.read(sincronizacaoProvider).temRede, isTrue);
  });

  test('depois de uma falha, o timer do backoff tenta de novo', () async {
    servidor.roteiro.add(ComportamentoDoServidor.falhar);
    await concluida('c1');
    ligar(
      politica: const PoliticaDeReenvio(
        atrasoInicial: Duration(milliseconds: 30),
      ),
    );
    // O 1º envio falha. O jitter sorteia uma espera entre 0 e 30 ms; depois
    // dela, o timer do worker envia de novo, sem nenhum gatilho externo.
    await esperar(const Duration(milliseconds: 60));

    expect(servidor.chamadas, 2);
    expect(await estado('c1'), EstadoDoEnvio.enviado);
  });

  test('o botão roda mesmo sem rede e devolve o relatório', () async {
    rede.atual = false;
    await concluida('c1');
    final container = ligar();
    await esperar();

    final relatorio = await container
        .read(sincronizacaoProvider.notifier)
        .sincronizar(forcar: true);

    expect(relatorio!.enviadas, 1);
    expect(container.read(sincronizacaoProvider).ultimo, same(relatorio));
  });
}
