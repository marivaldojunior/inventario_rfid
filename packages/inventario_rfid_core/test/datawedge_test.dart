import 'dart:math';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  final agora = DateTime(2026, 11, 29, 10);

  IntentDataWedge intent({
    String? source = 'rfid',
    String? dataString,
    List<List<int>> decodeData = const [],
  }) => IntentDataWedge(
    dataHora: agora,
    source: source,
    dataString: dataString,
    decodeData: decodeData,
  );

  List<String> codigos(IntentDataWedge i) =>
      interpretarDataWedge(i).map((l) => l.codigo).toList();

  group('normalizarEpc', () {
    test('tira os espaços e deixa o hexadecimal em maiúsculas', () {
      expect(
        normalizarEpc(' e280 1170 0000 0200 0000 0001 '),
        'E28011700000020000000001',
      );
      expect(normalizarEpc('e2801170\t0000'), 'E28011700000');
    });

    test('um texto que não é hexadecimal (hex to ASCII) fica como está', () {
      expect(normalizarEpc('  Patrimonio 42 '), 'Patrimonio 42');
    });
  });

  group('interpretarDataWedge', () {
    test('RFID: vários EPCs numa Intent, um por linha', () {
      final i = intent(
        dataString: 'e2801170000002000000000a\r\nE28011700000020000000002\n',
      );

      expect(codigos(i), [
        'E2801170000002000000000A',
        'E28011700000020000000002',
      ]);
      expect(
        interpretarDataWedge(i).every((l) => l.origem == OrigemDaTag.rfid),
        isTrue,
      );
      expect(interpretarDataWedge(i).first.dataHora, agora);
    });

    test('scanner: um código, com o conteúdo original', () {
      final i = intent(source: 'scanner', dataString: ' sala:101\n');

      final leituras = interpretarDataWedge(i);
      expect(leituras.single.codigo, 'sala:101');
      expect(leituras.single.origem, OrigemDaTag.codigoDeBarras);
    });

    test('a origem não diferencia maiúsculas e minúsculas', () {
      expect(codigos(intent(source: 'RFID', dataString: 'ab')), ['AB']);
    });

    test('ignora as outras origens e a origem ausente', () {
      expect(codigos(intent(source: 'msr', dataString: '1234')), isEmpty);
      expect(codigos(intent(source: null, dataString: '1234')), isEmpty);
    });

    test('sem texto, não gera leitura', () {
      expect(codigos(intent(dataString: '  \n ')), isEmpty);
      expect(codigos(intent()), isEmpty);
    });

    test('usa o decode_data só quando o data_string vem vazio', () {
      final ascii = 'e2801170'.codeUnits;
      expect(codigos(intent(dataString: '', decodeData: [ascii])), [
        'E2801170',
      ]);
      expect(codigos(intent(dataString: 'AAAA', decodeData: [ascii])), [
        'AAAA',
      ]);
    });

    test('decode_data binário vira hexadecimal', () {
      final binario = [0xE2, 0x80, 0x11, 0x70, 0x00, 0x01];
      expect(codigos(intent(decodeData: [binario])), ['E28011700001']);
    });
  });

  group('lote do DataWedge na sessão', () {
    test('a mesma tag com outro formato conta uma vez', () {
      final sessao = SessaoDeConferencia(sala: '101', esperados: {'E2801170'});
      final lote = interpretarLoteDataWedge([
        intent(dataString: 'E2801170'),
        intent(dataString: 'e280 1170'),
        intent(dataString: 'e2801170\nE2801170'),
      ]);

      expect(sessao.registrar(lote), 1);
      expect(sessao.totalDeLeituras, 4);
      expect(sessao.leiturasRepetidas, 3);
      expect(sessao.resultado.completa, isTrue);
    });

    // Teste de carga: imita uma leitura RFID real, com muitas repetições, em
    // formatos variados, várias tags por Intent e várias Intents por lote
    // (a janela do Kotlin). O número de itens únicos precisa ser exato.
    test('5.000 leituras com repetições geram os itens únicos certos', () {
      String epcDe(int n) =>
          'E2801170${n.toRadixString(16).toUpperCase().padLeft(16, '0')}';
      final presentes = [for (var i = 0; i < 400; i++) epcDe(i)];
      final deOutraSala = [for (var i = 0; i < 5; i++) epcDe(9000 + i)];
      final naoLidos = [for (var i = 0; i < 10; i++) epcDe(5000 + i)];
      final unicos = [...presentes, ...deOutraSala];

      final random = Random(2026);
      const total = 5000;
      // Cada tag aparece pelo menos uma vez; o resto são repetições.
      final sorteio = [
        ...unicos,
        for (var i = unicos.length; i < total; i++)
          unicos[random.nextInt(unicos.length)],
      ]..shuffle(random);

      String variante(String epc) => switch (random.nextInt(4)) {
        0 => epc,
        1 => epc.toLowerCase(),
        2 => [
          for (var i = 0; i < epc.length; i += 4) epc.substring(i, i + 4),
        ].join(' '),
        _ => ' $epc\r',
      };

      // Intents com 1 a 8 EPCs, e lotes com 1 a 60 Intents.
      final intents = <IntentDataWedge>[];
      for (var i = 0; i < sorteio.length;) {
        final fim = min(i + 1 + random.nextInt(8), sorteio.length);
        intents.add(
          intent(dataString: sorteio.sublist(i, fim).map(variante).join('\n')),
        );
        i = fim;
      }
      final sessao = SessaoDeConferencia(
        sala: '101',
        esperados: {...presentes, ...naoLidos},
      );
      var novos = 0;
      for (var i = 0; i < intents.length;) {
        final fim = min(i + 1 + random.nextInt(60), intents.length);
        novos += sessao.registrar(
          interpretarLoteDataWedge(intents.sublist(i, fim)),
        );
        i = fim;
      }

      expect(sessao.totalDeLeituras, total);
      expect(sessao.codigosUnicos, unicos.length);
      expect(novos, unicos.length);
      expect(sessao.leiturasRepetidas, total - unicos.length);
      expect(sessao.resultado.encontrados, presentes.toSet());
      expect(sessao.resultado.faltando, naoLidos.toSet());
      expect(sessao.resultado.sobrando, deOutraSala.toSet());
    });
  });
}
