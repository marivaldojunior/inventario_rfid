import 'dart:convert';
import 'dart:math';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  final inicio = DateTime.utc(2026, 11, 30, 9, 15, 0, 123, 456);

  RegistroDeConferencia exemplo({DateTime? fim}) => RegistroDeConferencia(
    id: 'c1',
    codigoDaSala: '101',
    nomeDaSala: 'Sala 101',
    inicio: inicio,
    fim: fim,
    esperados: {'B', 'A', 'C'},
    leituras: [
      LeituraRegistrada(
        codigo: 'A',
        origem: OrigemDaTag.rfid,
        primeiraLeitura: inicio,
        rssi: -48,
        vezes: 3,
      ),
      LeituraRegistrada(
        codigo: 'X',
        origem: OrigemDaTag.codigoDeBarras,
        primeiraLeitura: inicio.add(const Duration(seconds: 2)),
      ),
    ],
  );

  group('RegistroDeConferencia', () {
    test('calcula lidos, faltando e sobrando a partir das leituras', () {
      final c = exemplo();
      expect(c.estado, EstadoDaConferencia.emAndamento);
      expect(c.totalDeLeituras, 4);
      expect(c.resultado.encontrados, {'A'});
      expect(c.resultado.faltando, {'B', 'C'});
      expect(c.resultado.sobrando, {'X'});
    });

    test('concluir guarda o fim e muda o estado', () {
      final fim = inicio.add(const Duration(minutes: 3));
      final c = exemplo().concluir(fim);
      expect(c.estado, EstadoDaConferencia.concluida);
      expect(c.fim, fim);
      expect(c.leituras, exemplo().leituras);
    });
  });

  group('SessaoDeConferencia', () {
    test('gera as leituras registradas, com a primeira origem', () {
      final sessao = SessaoDeConferencia(sala: '101', esperados: {'A'});
      final t0 = DateTime.utc(2026);
      sessao.registrar([
        LeituraDeTag(codigo: 'A', origem: OrigemDaTag.rfid, dataHora: t0),
        LeituraDeTag(
          codigo: 'A',
          origem: OrigemDaTag.codigoDeBarras,
          dataHora: t0.add(const Duration(seconds: 1)),
        ),
      ]);

      expect(sessao.leituras, [
        LeituraRegistrada(
          codigo: 'A',
          origem: OrigemDaTag.rfid,
          primeiraLeitura: t0,
          vezes: 2,
        ),
      ]);
    });

    test('retomada continua a contagem das leituras salvas', () {
      final salvo = exemplo();
      final sessao = SessaoDeConferencia.retomada(
        sala: salvo.nomeDaSala,
        esperados: salvo.esperados,
        leituras: salvo.leituras,
      );
      expect(sessao.totalDeLeituras, 4);
      expect(sessao.codigosUnicos, 2);

      final novos = sessao.registrar([
        LeituraDeTag(codigo: 'A', origem: OrigemDaTag.rfid, dataHora: inicio),
        LeituraDeTag(codigo: 'B', origem: OrigemDaTag.nfc, dataHora: inicio),
      ]);

      expect(novos, 1);
      expect(sessao.totalDeLeituras, 6);
      expect(sessao.leituras.first.vezes, 4);
      expect(sessao.resultado.faltando, {'C'});
    });
  });

  group('formato JSON', () {
    test('ida e volta preserva a conferência', () {
      final original = exemplo(fim: inicio.add(const Duration(minutes: 5)));
      final texto = codificarConferenciaEmTexto(original);
      final lido = decodificarConferenciaDeTexto(texto).valorOuNull!;

      expect(lido.id, original.id);
      expect(lido.codigoDaSala, '101');
      expect(lido.nomeDaSala, 'Sala 101');
      expect(lido.operador, isNull);
      expect(lido.fim, isNotNull);
      expect(lido.esperados, original.esperados);
      expect(lido.leituras.map((l) => l.codigo), ['A', 'X']);
      expect(lido.leituras.first.rssi, -48);
      expect(lido.leituras.first.vezes, 3);
      expect(lido.leituras.last.origem, OrigemDaTag.codigoDeBarras);
      // Uma 2ª ida gera o mesmo texto: o formato é estável.
      expect(codificarConferenciaEmTexto(lido), texto);
    });

    test('escreve a versão, nomes fixos e datas UTC em milissegundos', () {
      final json = codificarConferencia(exemplo());

      expect(json['formato'], versaoDoFormato);
      expect(json['estado'], 'em_andamento');
      expect(json['fim'], isNull);
      expect(json['inicio'], '2026-11-30T09:15:00.123Z');
      expect(json['esperados'], ['A', 'B', 'C']);
      final leituras = json['leituras']! as List;
      expect((leituras.last as Map)['origem'], 'codigo_de_barras');
      expect(json['resumo'], {
        'lidos': 2,
        'encontrados': 1,
        'faltando': ['B', 'C'],
        'sobrando': ['X'],
        'totalDeLeituras': 4,
      });
    });

    test('converte uma data local para UTC', () {
      final local = DateTime(2026, 11, 30, 10);
      final json = codificarConferencia(
        RegistroDeConferencia(
          id: 'c',
          codigoDaSala: 's',
          nomeDaSala: 'S',
          inicio: local,
          esperados: const {},
          leituras: const [],
        ),
      );
      expect(DateTime.parse(json['inicio']! as String), local.toUtc());
    });

    test('recusa uma versão mais nova', () {
      final json = codificarConferencia(exemplo())..['formato'] = 2;
      expect(
        decodificarConferencia(json),
        const Falha<RegistroDeConferencia, ErroDeFormato>(
          VersaoNaoSuportada(2),
        ),
      );
    });

    test('ignora campos desconhecidos (campo opcional novo)', () {
      final json = codificarConferencia(exemplo())..['coletor'] = 'MC3300';
      expect(decodificarConferencia(json).ehSucesso, isTrue);
    });

    test('aponta o campo inválido', () {
      Object? erro(void Function(Map<String, Object?>) estragar) {
        final json = jsonDecode(
          codificarConferenciaEmTexto(exemplo()),
        ) as Map<String, Object?>;
        estragar(json);
        return switch (decodificarConferencia(json)) {
          Falha(:final motivo) => motivo,
          Sucesso() => null,
        };
      }

      expect(erro((j) => j.remove('formato')), const CampoInvalido('formato'));
      expect(erro((j) => j['id'] = 7), const CampoInvalido('id'));
      expect(
        erro((j) => (j['sala']! as Map)['codigo'] = null),
        const CampoInvalido('sala.codigo'),
      );
      expect(erro((j) => j['inicio'] = 'ontem'), const CampoInvalido('inicio'));
      expect(
        erro((j) => ((j['leituras']! as List).first as Map)['origem'] = 'gps'),
        const CampoInvalido('leituras.origem'),
      );
      expect(
        erro((j) => ((j['leituras']! as List).first as Map)['vezes'] = 0),
        const CampoInvalido('leituras.vezes'),
      );
    });

    test('um texto que não é JSON vira CampoInvalido("json")', () {
      expect(
        decodificarConferenciaDeTexto('{oi'),
        const Falha<RegistroDeConferencia, ErroDeFormato>(
          CampoInvalido('json'),
        ),
      );
    });
  });

  group('gerarUuidV4', () {
    final formato = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );

    test('segue o formato da versão 4', () {
      for (var i = 0; i < 100; i++) {
        expect(gerarUuidV4(), matches(formato));
      }
    });

    test('não repete em 10.000 chaves', () {
      final chaves = {for (var i = 0; i < 10000; i++) gerarUuidV4()};
      expect(chaves, hasLength(10000));
    });

    test('com a mesma semente, gera a mesma chave', () {
      expect(gerarUuidV4(Random(1)), gerarUuidV4(Random(1)));
    });
  });
}
