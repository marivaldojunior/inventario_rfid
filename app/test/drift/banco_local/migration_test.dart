// Gerado pelo "dart run drift_dev make-migrations" e adaptado: os comentários
// e os dados do teste de integridade são deste projeto.
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_app/src/infra/banco/banco_local.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  // Para cada par de versões: cria o banco com o esquema salvo da versão
  // antiga, roda a migração do app e compara com o esquema salvo da nova.
  group('migrações sem dados', () {
    const versoes = GeneratedHelper.versions;
    for (final (i, de) in versoes.indexed) {
      group('da v$de', () {
        for (final para in versoes.skip(i + 1)) {
          test('para a v$para', () async {
            final schema = await verifier.schemaAt(de);
            final db = BancoLocal(schema.newConnection());
            await verifier.migrateAndValidate(db, para);
            await db.close();
          });
        }
      });
    }
  });

  // A v2 só cria a fila. O teste confirma que uma conferência em andamento,
  // salva por um app com a v1, continua no banco depois da atualização (a
  // retomada não pode perder dados numa atualização do app).
  test('v1 → v2 preserva as conferências e as leituras', () async {
    const conferencia = v1.ConferenciasData(
      id: 'c1',
      codigoDaSala: '101',
      nomeDaSala: 'Sala 101',
      inicio: '2026-11-30T09:00:00.000Z',
      esperados: '["A","B"]',
    );
    const leitura = v1.LeiturasData(
      conferenciaId: 'c1',
      codigo: 'A',
      origem: 'rfid',
      primeiraLeitura: '2026-11-30T09:01:00.000Z',
      rssi: -50,
      vezes: 3,
      ordem: 0,
    );

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: BancoLocal.new,
      createItems: (batch, antigo) {
        batch.insert(antigo.conferencias, conferencia);
        batch.insert(antigo.leituras, leitura);
      },
      validateItems: (novo) async {
        expect(await novo.select(novo.conferencias).get(), const [
          v2.ConferenciasData(
            id: 'c1',
            codigoDaSala: '101',
            nomeDaSala: 'Sala 101',
            inicio: '2026-11-30T09:00:00.000Z',
            esperados: '["A","B"]',
          ),
        ]);
        expect(await novo.select(novo.leituras).get(), const [
          v2.LeiturasData(
            conferenciaId: 'c1',
            codigo: 'A',
            origem: 'rfid',
            primeiraLeitura: '2026-11-30T09:01:00.000Z',
            rssi: -50,
            vezes: 3,
            ordem: 0,
          ),
        ]);
        expect(await novo.select(novo.filaDeEnvio).get(), isEmpty);
      },
    );
  });
}
