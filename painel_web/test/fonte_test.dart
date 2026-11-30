import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_web/src/dados/fonte_de_conferencias.dart';

void main() {
  test('o JSON de exemplo tem 6 conferências e 2 registros ignorados', () {
    final carga = lerListaDeConferencias(
      File('assets/conferencias_exemplo.json').readAsStringSync(),
    );
    expect(carga.conferencias, hasLength(6));
    expect(carga.ignorados.map((i) => (i.posicao, i.motivo)), [
      (6, const VersaoNaoSuportada(2)),
      (7, const CampoInvalido('sala')),
    ]);
  });

  test('o JSON lido pelo painel volta igual ao JSON do app', () {
    // O painel e o app usam o mesmo `_core`: o que o app codifica, o painel
    // lê sem perda.
    final original = RegistroDeConferencia(
      id: 'id-1',
      codigoDaSala: '101',
      nomeDaSala: 'Almoxarifado',
      inicio: DateTime.utc(2026, 11, 10, 12),
      fim: DateTime.utc(2026, 11, 10, 12, 30),
      esperados: const {'A', 'B'},
      leituras: [
        LeituraRegistrada(
          codigo: 'A',
          origem: OrigemDaTag.rfid,
          primeiraLeitura: DateTime.utc(2026, 11, 10, 12, 1),
          rssi: -50,
          vezes: 3,
        ),
      ],
    );
    final texto = jsonEncode([codificarConferencia(original)]);
    final lida = lerListaDeConferencias(texto).conferencias.single;
    expect(lida.id, original.id);
    expect(lida.leituras, original.leituras);
    expect(lida.resultado.faltando, {'B'});
  });

  test('um texto que não é lista falha a carga inteira', () {
    expect(() => lerListaDeConferencias('{}'), throwsFormatException);
    expect(() => lerListaDeConferencias('não é json'), throwsFormatException);
  });

  test('um item que não é objeto é ignorado, e não derruba a lista', () {
    final carga = lerListaDeConferencias('[42]');
    expect(carga.conferencias, isEmpty);
    expect(carga.ignorados.single.motivo, const CampoInvalido('json'));
  });

  group('FonteHttp', () {
    test('lê GET <base>/conferencias em UTF-8, mesmo sem charset', () async {
      late Uri pedida;
      final cliente = MockClient((pedido) async {
        pedida = pedido.url;
        // Sem `charset` no cabeçalho, o `body` usaria Latin-1 e "reuniões"
        // viria errado.
        return http.Response.bytes(
          utf8.encode(
            File('assets/conferencias_exemplo.json').readAsStringSync(),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final fonte = FonteHttp(
        base: Uri.parse('https://exemplo.test/api/'),
        cliente: cliente,
      );

      final carga = await fonte.carregar();

      expect(pedida.toString(), 'https://exemplo.test/api/conferencias');
      expect(
        carga.conferencias.map((c) => c.nomeDaSala),
        contains('Sala de reuniões'),
      );
    });

    test('uma resposta diferente de 200 falha a carga', () async {
      final fonte = FonteHttp(
        base: Uri.parse('https://exemplo.test/'),
        cliente: MockClient((_) async => http.Response('erro', 503)),
      );
      await expectLater(fonte.carregar(), throwsA(isA<http.ClientException>()));
    });
  });
}
