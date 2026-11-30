import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/infra/banco/banco_local.dart';
import 'package:inventario_rfid_app/src/infra/repositorio_drift.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

void main() {
  // Cada teste abre um banco novo em memória, de propósito.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late BancoLocal banco;
  late RepositorioDeConferenciasDrift repositorio;
  final t0 = DateTime.utc(2026, 11, 30, 9, 0, 0, 250);

  RegistroDeConferencia conferencia(
    String id, {
    DateTime? inicio,
    DateTime? fim,
    List<LeituraRegistrada>? leituras,
  }) => RegistroDeConferencia(
    id: id,
    codigoDaSala: '101',
    nomeDaSala: 'Sala 101',
    inicio: inicio ?? t0,
    fim: fim,
    esperados: const {'A', 'B', 'C'},
    leituras:
        leituras ??
        [
          LeituraRegistrada(
            codigo: 'B',
            origem: OrigemDaTag.rfid,
            primeiraLeitura: t0,
            rssi: -51,
            vezes: 4,
          ),
          // Mesma hora da anterior: a ordem vem da coluna `ordem`.
          LeituraRegistrada(
            codigo: 'A',
            origem: OrigemDaTag.codigoDeBarras,
            primeiraLeitura: t0,
          ),
        ],
  );

  ItemDaFila envio(String id, [String chave = 'k1']) =>
      ItemDaFila.novo(conferenciaId: id, chaveDeIdempotencia: chave, agora: t0);

  setUp(() {
    // O SQLite em memória roda no mesmo isolate: o teste não precisa do
    // `path_provider` nem de um arquivo.
    banco = BancoLocal(NativeDatabase.memory());
    repositorio = RepositorioDeConferenciasDrift(banco);
  });

  tearDown(() => banco.close());

  test('grava e lê uma conferência com as leituras na ordem', () async {
    await repositorio.salvarEmAndamento(conferencia('c1'));

    final lida = (await repositorio.buscar('c1'))!;

    expect(lida.estado, EstadoDaConferencia.emAndamento);
    expect(lida.inicio, t0);
    expect(lida.esperados, {'A', 'B', 'C'});
    expect(lida.leituras, conferencia('c1').leituras);
    expect(await repositorio.buscar('nada'), isNull);
  });

  test('uma data local volta como o mesmo instante, em UTC', () async {
    final local = DateTime(2026, 11, 30, 7, 30);
    await repositorio.salvarEmAndamento(conferencia('c1', inicio: local));

    final lida = (await repositorio.buscar('c1'))!;

    expect(lida.inicio.isUtc, isTrue);
    expect(lida.inicio.isAtSameMomentAs(local), isTrue);
  });

  test('gravar de novo acrescenta leituras e atualiza as vezes', () async {
    await repositorio.salvarEmAndamento(conferencia('c1'));
    await repositorio.salvarEmAndamento(
      conferencia(
        'c1',
        leituras: [
          ...conferencia('c1').leituras.map(
            (l) => LeituraRegistrada(
              codigo: l.codigo,
              origem: l.origem,
              primeiraLeitura: l.primeiraLeitura,
              rssi: l.rssi,
              vezes: l.vezes + 1,
            ),
          ),
          LeituraRegistrada(
            codigo: 'X',
            origem: OrigemDaTag.nfc,
            primeiraLeitura: t0,
          ),
        ],
      ),
    );

    final lida = (await repositorio.buscar('c1'))!;
    expect(lida.leituras.map((l) => '${l.codigo}${l.vezes}'), [
      'B5',
      'A2',
      'X1',
    ]);
  });

  test(
    'ultimaEmAndamento devolve a mais recente e ignora as concluídas',
    () async {
      await repositorio.salvarEmAndamento(conferencia('antiga'));
      await repositorio.salvarEmAndamento(
        conferencia('nova', inicio: t0.add(const Duration(hours: 1))),
      );
      expect((await repositorio.ultimaEmAndamento())!.id, 'nova');

      await repositorio.concluir(
        conferencia('nova', fim: t0.add(const Duration(hours: 2))),
        envio('nova'),
      );
      expect((await repositorio.ultimaEmAndamento())!.id, 'antiga');
    },
  );

  test('concluir grava a conferência e o item da fila juntos', () async {
    final fim = t0.add(const Duration(minutes: 5));
    await repositorio.concluir(conferencia('c1', fim: fim), envio('c1'));

    expect((await repositorio.buscar('c1'))!.fim, fim);
    expect(await repositorio.itensDaFila(), [envio('c1')]);
  });

  test('concluir de novo mantém a chave de idempotência original', () async {
    await repositorio.concluir(conferencia('c1', fim: t0), envio('c1', 'k1'));
    await repositorio.concluir(conferencia('c1', fim: t0), envio('c1', 'k2'));

    final fila = await repositorio.itensDaFila();
    expect(fila.single.chaveDeIdempotencia, 'k1');
  });

  test('atualizarEnvio salva o novo estado', () async {
    await repositorio.concluir(conferencia('c1', fim: t0), envio('c1'));
    final falhou = envio('c1').iniciarEnvio().falhaTemporaria(
      erro: 'HTTP 503',
      agora: t0,
      politica: const PoliticaDeReenvio(),
      random: Random(1),
    );

    await repositorio.atualizarEnvio(falhou);

    expect(await repositorio.itensDaFila(), [falhou]);
  });

  test('descartar apaga as leituras e o item da fila (cascade)', () async {
    await repositorio.concluir(conferencia('c1', fim: t0), envio('c1'));

    await repositorio.descartar('c1');

    expect(await repositorio.buscar('c1'), isNull);
    expect(await banco.select(banco.leituras).get(), isEmpty);
    expect(await repositorio.itensDaFila(), isEmpty);
  });

  test('observar emite de novo quando o envio muda', () async {
    await repositorio.concluir(conferencia('c1', fim: t0), envio('c1'));
    final estados = repositorio.observar().map(
      (lista) => lista.single.envio!.estado,
    );

    final esperado = expectLater(
      estados,
      emitsInOrder([EstadoDoEnvio.pendente, EstadoDoEnvio.enviando]),
    );
    await Future<void>.delayed(Duration.zero);
    await repositorio.atualizarEnvio(envio('c1').iniciarEnvio());
    await esperado;
  });

  test('observarUma mostra a conferência em andamento sem envio', () async {
    await repositorio.salvarEmAndamento(conferencia('c1'));

    final salva = await repositorio.observarUma('c1').first;

    expect(salva!.conferencia.id, 'c1');
    expect(salva.envio, isNull);
    expect(await repositorio.observarUma('nada').first, isNull);
  });

  test('o Sincronizador do _core funciona com o banco real', () async {
    final servidor = ServidorDeConferenciasFake()
      ..roteiro.add(ComportamentoDoServidor.perderResposta);
    final sincronizador = Sincronizador(
      repositorio: repositorio,
      servidor: servidor,
      agora: () => t0,
    );
    await repositorio.concluir(conferencia('c1', fim: t0), envio('c1'));

    await sincronizador.sincronizar();
    final relatorio = await sincronizador.sincronizar(forcar: true);

    expect(relatorio.duplicadas, 1);
    expect(servidor.recebidas, hasLength(1));
    expect(servidor.recebidas['k1']!.leituras, conferencia('c1').leituras);
    expect(
      (await repositorio.itensDaFila()).single.estado,
      EstadoDoEnvio.enviado,
    );
  });
}
