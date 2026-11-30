import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'banco_local.steps.dart';

part 'banco_local.g.dart';

/// Uma conferência (em andamento ou concluída).
@DataClassName('LinhaDeConferencia')
class Conferencias extends Table {
  TextColumn get id => text()();
  TextColumn get codigoDaSala => text()();
  TextColumn get nomeDaSala => text()();
  TextColumn get operador => text().nullable()();
  DateTimeColumn get inicio => dateTime()();

  /// `null` = em andamento. O estado não tem coluna própria: assim, o banco
  /// não guarda um estado diferente da data de fim.
  DateTimeColumn get fim => dateTime().nullable()();

  // Os esperados ficam num texto JSON, e não numa tabela: o app sempre lê a
  // lista inteira e nunca procura um código esperado com SQL. O trade-off: o
  // SQL não consegue filtrar por item esperado.
  TextColumn get esperados => text().map(const ConversorDeCodigos())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Uma linha por código lido (veja `LeituraRegistrada` no `_core`).
@DataClassName('LinhaDeLeitura')
class Leituras extends Table {
  TextColumn get conferenciaId =>
      text().references(Conferencias, #id, onDelete: KeyAction.cascade)();
  TextColumn get codigo => text()();

  // `textEnum` guarda o nome do valor (`rfid`), e não o índice: uma nova
  // origem no meio do enum não muda o significado das linhas antigas. Um
  // valor renomeado precisa de uma migração.
  TextColumn get origem => textEnum<OrigemDaTag>()();
  DateTimeColumn get primeiraLeitura => dateTime()();
  IntColumn get rssi => integer().nullable()();
  IntColumn get vezes => integer()();

  /// Posição na ordem da leitura. Várias leituras de um lote têm a mesma
  /// hora, então a hora sozinha não ordena.
  IntColumn get ordem => integer()();

  @override
  Set<Column> get primaryKey => {conferenciaId, codigo};
}

/// A fila de envio: um item por conferência concluída (versão 2 do esquema).
@DataClassName('LinhaDaFila')
class FilaDeEnvio extends Table {
  TextColumn get conferenciaId =>
      text().references(Conferencias, #id, onDelete: KeyAction.cascade)();
  TextColumn get chaveDeIdempotencia => text().unique()();
  TextColumn get estado => textEnum<EstadoDoEnvio>()();
  IntColumn get tentativas => integer()();
  DateTimeColumn get proximaTentativaEm => dateTime()();
  DateTimeColumn get criadoEm => dateTime()();
  TextColumn get ultimoErro => text().nullable()();

  @override
  Set<Column> get primaryKey => {conferenciaId};
}

/// Um conjunto de códigos em JSON, ordenado: o mesmo conjunto gera sempre o
/// mesmo texto.
class ConversorDeCodigos extends TypeConverter<Set<String>, String> {
  const ConversorDeCodigos();

  @override
  Set<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List).cast<String>().toSet();

  @override
  String toSql(Set<String> value) => jsonEncode(value.toList()..sort());
}

/// O banco local (SQLite com o Drift).
///
/// Para mudar o esquema:
/// 1. Mude as tabelas e aumente o [schemaVersion].
/// 2. Rode `dart run build_runner build` e
///    `dart run drift_dev make-migrations` na pasta `app`.
/// 3. Escreva o passo novo no `stepByStep` e rode o teste gerado em
///    `test/drift/`.
///
/// O `make-migrations` guarda o esquema de cada versão em `drift_schemas/`.
/// Assim, o teste de migração compara o banco migrado com o esquema real de
/// cada versão, e não com o código atual (fonte: drift.simonbinder.eu,
/// página "Migrations").
@DriftDatabase(tables: [Conferencias, Leituras, FilaDeEnvio])
class BancoLocal extends _$BancoLocal {
  BancoLocal(super.e);

  /// O banco no arquivo do app.
  ///
  /// O `driftDatabase` (pacote `drift_flutter`) abre o SQLite num isolate
  /// próprio: as consultas e as gravações das leituras não travam a UI.
  ///
  /// Armadilha (isolates): um 2º isolate que abre o mesmo arquivo com outra
  /// conexão (um worker em segundo plano, por exemplo) não avisa as
  /// consultas `watch` deste isolate, e as 2 conexões disputam o arquivo
  /// ("database is locked"). Para um 2º isolate, use
  /// `DriftNativeOptions(shareAcrossIsolates: true)`, que compartilha uma
  /// conexão pelo `IsolateNameServer` (ADR 0004).
  factory BancoLocal.doAparelho() =>
      BancoLocal(driftDatabase(name: 'inventario_rfid'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.filaDeEnvio);
      },
    ),
    // Armadilha: o SQLite vem com as chaves estrangeiras desligadas, em cada
    // conexão. Sem este PRAGMA, o `onDelete: cascade` não apaga nada.
    beforeOpen: (detalhes) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
