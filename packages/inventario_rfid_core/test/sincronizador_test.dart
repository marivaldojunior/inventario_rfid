import 'dart:math';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  late RepositorioDeConferenciasEmMemoria repositorio;
  late ServidorDeConferenciasFake servidor;
  late DateTime agora;
  late Sincronizador sincronizador;

  RegistroDeConferencia conferencia(String id) => RegistroDeConferencia(
    id: id,
    codigoDaSala: '101',
    nomeDaSala: 'Sala 101',
    inicio: DateTime.utc(2026, 11, 30, 9),
    fim: DateTime.utc(2026, 11, 30, 9, 5),
    esperados: const {'A', 'B'},
    leituras: [
      LeituraRegistrada(
        codigo: 'A',
        origem: OrigemDaTag.rfid,
        primeiraLeitura: DateTime.utc(2026, 11, 30, 9, 1),
      ),
    ],
  );

  Future<void> concluir(String id) => repositorio.concluir(
    conferencia(id),
    ItemDaFila.novo(
      conferenciaId: id,
      chaveDeIdempotencia: 'chave-$id',
      agora: agora,
    ),
  );

  Future<ItemDaFila> item(String id) async => (await repositorio.itensDaFila())
      .singleWhere((i) => i.conferenciaId == id);

  setUp(() {
    repositorio = RepositorioDeConferenciasEmMemoria();
    servidor = ServidorDeConferenciasFake(semente: 1);
    agora = DateTime.utc(2026, 11, 30, 10);
    sincronizador = Sincronizador(
      repositorio: repositorio,
      servidor: servidor,
      politica: const PoliticaDeReenvio(
        atrasoInicial: Duration(seconds: 10),
        limiteDeTentativas: 3,
      ),
      tempoLimite: const Duration(milliseconds: 20),
      agora: () => agora,
      random: Random(1),
    );
  });

  tearDown(() => repositorio.fechar());

  test('envia os itens pendentes e marca como enviados', () async {
    await concluir('c1');
    await concluir('c2');

    final relatorio = await sincronizador.sincronizar();

    expect(relatorio.enviadas, 2);
    expect(relatorio.pendentes, 0);
    expect((await item('c1')).estado, EstadoDoEnvio.enviado);
    expect(servidor.recebidas.keys, {'chave-c1', 'chave-c2'});
    expect(servidor.recebidas['chave-c1']!.leituras.single.codigo, 'A');
  });

  test('não envia uma conferência em andamento', () async {
    await repositorio.salvarEmAndamento(conferencia('c1'));
    final relatorio = await sincronizador.sincronizar();
    expect(relatorio.enviadas, 0);
    expect(servidor.chamadas, 0);
  });

  test('falha temporária espera o backoff e depois envia', () async {
    await concluir('c1');
    servidor.roteiro.add(ComportamentoDoServidor.falhar);

    final primeira = await sincronizador.sincronizar();
    expect(primeira.falhasTemporarias, 1);
    expect(primeira.pendentes, 1);
    final espera = (await item('c1')).proximaTentativaEm;
    expect(primeira.proximaTentativaEm, espera);

    // Antes da hora: não tenta.
    agora = espera.subtract(const Duration(milliseconds: 1));
    await sincronizador.sincronizar();
    expect(servidor.chamadas, 1);

    agora = espera;
    final segunda = await sincronizador.sincronizar();
    expect(segunda.enviadas, 1);
    expect((await item('c1')).estado, EstadoDoEnvio.enviado);
    expect((await item('c1')).tentativas, 2);
  });

  test('tempo esgotado conta como falha temporária', () async {
    await concluir('c1');
    servidor.roteiro.add(ComportamentoDoServidor.travar);

    final relatorio = await sincronizador.sincronizar();

    expect(relatorio.falhasTemporarias, 1);
    final i = await item('c1');
    expect(i.estado, EstadoDoEnvio.pendente);
    expect(i.ultimoErro, startsWith('Tempo esgotado'));
  });

  test(
    'resposta perdida: o reenvio volta duplicado e o servidor guarda 1 vez',
    () async {
      await concluir('c1');
      servidor.roteiro.add(ComportamentoDoServidor.perderResposta);

      await sincronizador.sincronizar();
      expect((await item('c1')).estado, EstadoDoEnvio.pendente);
      expect(servidor.recebidas, hasLength(1));

      final relatorio = await sincronizador.sincronizar(forcar: true);

      expect(relatorio.enviadas, 1);
      expect(relatorio.duplicadas, 1);
      expect(servidor.chamadas, 2);
      expect(servidor.recebidas, hasLength(1));
      expect((await item('c1')).estado, EstadoDoEnvio.enviado);
    },
  );

  test('o servidor falso recusa a mesma chave com outro conteúdo', () async {
    final c = conferencia('c1');
    await servidor.enviar(chaveDeIdempotencia: 'k', conferencia: c);
    final resposta = await servidor.enviar(
      chaveDeIdempotencia: 'k',
      conferencia: RegistroDeConferencia(
        id: c.id,
        codigoDaSala: c.codigoDaSala,
        nomeDaSala: 'Outro nome',
        inicio: c.inicio,
        esperados: c.esperados,
        leituras: c.leituras,
      ),
    );
    expect(resposta, isA<FalhaPermanente>());
  });

  test('falha permanente vai para falhou sem novas tentativas', () async {
    await concluir('c1');
    servidor.roteiro.add(ComportamentoDoServidor.recusar);

    final relatorio = await sincronizador.sincronizar();
    expect(relatorio.falhasPermanentes, 1);

    agora = agora.add(const Duration(days: 1));
    await sincronizador.sincronizar();
    expect(servidor.chamadas, 1);
    expect((await item('c1')).estado, EstadoDoEnvio.falhou);
  });

  test('depois do limite de tentativas, o item vai para falhou', () async {
    await concluir('c1');
    servidor.roteiro.addAll(List.filled(3, ComportamentoDoServidor.falhar));

    for (var i = 0; i < 3; i++) {
      agora = agora.add(const Duration(hours: 1));
      await sincronizador.sincronizar();
    }

    final i = await item('c1');
    expect(i.estado, EstadoDoEnvio.falhou);
    expect(i.tentativas, 3);
  });

  test('forcar tira de falhou e ignora o backoff', () async {
    await concluir('c1');
    servidor.roteiro.add(ComportamentoDoServidor.recusar);
    await sincronizador.sincronizar();
    expect((await item('c1')).estado, EstadoDoEnvio.falhou);

    final relatorio = await sincronizador.sincronizar(forcar: true);

    expect(relatorio.enviadas, 1);
    expect((await item('c1')).estado, EstadoDoEnvio.enviado);
  });

  test('um item preso em "enviando" (app morto) é reenviado', () async {
    await concluir('c1');
    await repositorio.atualizarEnvio((await item('c1')).iniciarEnvio());

    final relatorio = await sincronizador.sincronizar();

    expect(relatorio.enviadas, 1);
    expect((await item('c1')).tentativas, 2);
  });

  test('2 chamadas juntas rodam uma rodada só', () async {
    await concluir('c1');
    final a = sincronizador.sincronizar();
    final b = sincronizador.sincronizar();
    expect(sincronizador.sincronizando, isTrue);

    await Future.wait([a, b]);

    expect(servidor.chamadas, 1);
    expect(sincronizador.sincronizando, isFalse);
  });

  test('um forcar durante uma rodada roda outra depois', () async {
    await concluir('c1');
    servidor.roteiro.add(ComportamentoDoServidor.falhar);
    final a = sincronizador.sincronizar();
    final b = sincronizador.sincronizar(forcar: true);

    expect((await a).falhasTemporarias, 1);
    expect((await b).enviadas, 1);
    expect(servidor.chamadas, 2);
  });

  test('uma exceção do servidor vira falha temporária', () async {
    final sincronizadorComErro = Sincronizador(
      repositorio: repositorio,
      servidor: _ServidorQueLanca(),
      agora: () => agora,
    );
    await concluir('c1');

    final relatorio = await sincronizadorComErro.sincronizar();

    expect(relatorio.falhasTemporarias, 1);
    expect((await item('c1')).ultimoErro, contains('Erro inesperado'));
  });

  test('o servidor falso sorteia falhas com a semente', () async {
    final fake = ServidorDeConferenciasFake(chanceDeFalha: 0.5, semente: 42);
    final respostas = [
      for (var i = 0; i < 40; i++)
        await fake.enviar(
          chaveDeIdempotencia: 'k$i',
          conferencia: conferencia('c$i'),
        ),
    ];
    final falhas = respostas.whereType<FalhaTemporaria>().length;
    expect(falhas, inInclusiveRange(10, 30));
    expect(fake.recebidas, hasLength(40 - falhas));
  });
}

final class _ServidorQueLanca implements ServidorDeConferencias {
  @override
  Future<RespostaDoEnvio> enviar({
    required String chaveDeIdempotencia,
    required RegistroDeConferencia conferencia,
  }) => throw StateError('bug no adapter');
}
