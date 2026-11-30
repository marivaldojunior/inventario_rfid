import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inventario_rfid_app/src/infra/servidor_http.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

void main() {
  final conferencia = RegistroDeConferencia(
    id: 'c1',
    codigoDaSala: '101',
    nomeDaSala: 'Sala 101',
    inicio: DateTime.utc(2026, 11, 30, 9),
    fim: DateTime.utc(2026, 11, 30, 9, 5),
    esperados: const {'A'},
    leituras: [
      LeituraRegistrada(
        codigo: 'A',
        origem: OrigemDaTag.rfid,
        primeiraLeitura: DateTime.utc(2026, 11, 30, 9, 1),
      ),
    ],
  );

  Future<RespostaDoEnvio> enviarCom(MockClient cliente) =>
      ServidorDeConferenciasHttp(
        urlBase: Uri.parse('https://api.teste.invalid/v1/'),
        cliente: cliente,
      ).enviar(chaveDeIdempotencia: 'chave-1', conferencia: conferencia);

  test('faz POST com a chave no cabeçalho e o JSON versionado', () async {
    late http.Request recebido;
    final resposta = await enviarCom(
      MockClient((pedido) async {
        recebido = pedido;
        return http.Response('', 201);
      }),
    );

    expect(resposta, const EnvioAceito());
    expect(recebido.method, 'POST');
    expect(
      recebido.url.toString(),
      'https://api.teste.invalid/v1/conferencias',
    );
    expect(recebido.headers['Idempotency-Key'], 'chave-1');
    expect(recebido.headers['Content-Type'], startsWith('application/json'));
    final corpo = jsonDecode(recebido.body) as Map<String, Object?>;
    expect(corpo['formato'], versaoDoFormato);
    expect(decodificarConferencia(corpo).valorOuNull!.id, 'c1');
  });

  test('classifica os status HTTP', () {
    expect(classificarStatus(201), const EnvioAceito());
    expect(classificarStatus(200), const EnvioAceito(duplicado: true));
    for (final status in [408, 409, 429, 500, 503]) {
      expect(
        classificarStatus(status),
        isA<FalhaTemporaria>(),
        reason: '$status',
      );
    }
    for (final status in [400, 401, 404, 422]) {
      expect(
        classificarStatus(status),
        isA<FalhaPermanente>(),
        reason: '$status',
      );
    }
  });

  test('sem conexão vira falha temporária', () async {
    final resposta = await enviarCom(
      MockClient((_) => throw http.ClientException('Connection refused')),
    );

    expect(resposta, isA<FalhaTemporaria>());
    expect(
      (resposta as FalhaTemporaria).motivo,
      contains('Connection refused'),
    );
  });
}
