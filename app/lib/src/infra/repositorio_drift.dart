import 'package:drift/drift.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'banco/banco_local.dart';

/// [RepositorioDeConferencias] no SQLite, com o Drift.
///
/// As datas vão para o banco em UTC. O `DateTime` do Dart compara o fuso
/// também (`==` é falso entre 10:00 UTC e 07:00 local do mesmo instante).
/// Com tudo em UTC, o valor lido do banco é igual ao valor gravado. As telas
/// convertem para a hora local.
final class RepositorioDeConferenciasDrift
    implements RepositorioDeConferencias {
  RepositorioDeConferenciasDrift(this._banco);

  final BancoLocal _banco;

  @override
  Future<void> salvarEmAndamento(RegistroDeConferencia conferencia) =>
      _banco.transaction(() => _gravar(conferencia));

  @override
  Future<void> concluir(RegistroDeConferencia conferencia, ItemDaFila envio) =>
      _banco.transaction(() async {
        await _gravar(conferencia);
        // `insertOrIgnore`: uma conferência que já está na fila mantém a
        // chave de idempotência original. Uma chave nova faria o servidor
        // criar uma 2ª cópia.
        await _banco
            .into(_banco.filaDeEnvio)
            .insert(_linhaDaFila(envio), mode: InsertMode.insertOrIgnore);
      });

  Future<void> _gravar(RegistroDeConferencia c) async {
    // Armadilha: `insertOnConflictUpdate` gera `INSERT ... ON CONFLICT DO
    // UPDATE`. O `InsertMode.replace` (`INSERT OR REPLACE`) apaga a linha
    // antiga e insere outra, e o `ON DELETE CASCADE` apagaria as leituras e
    // o item da fila.
    await _banco
        .into(_banco.conferencias)
        .insertOnConflictUpdate(
          ConferenciasCompanion.insert(
            id: c.id,
            codigoDaSala: c.codigoDaSala,
            nomeDaSala: c.nomeDaSala,
            operador: Value(c.operador),
            inicio: c.inicio.toUtc(),
            fim: Value(c.fim?.toUtc()),
            esperados: c.esperados,
          ),
        );
    // As leituras de uma conferência só crescem: um upsert de todas basta,
    // sem apagar nada. Um `batch` manda tudo ao isolate do banco de uma vez.
    await _banco.batch(
      (b) => b.insertAllOnConflictUpdate(_banco.leituras, [
        for (final (ordem, l) in c.leituras.indexed)
          LeiturasCompanion.insert(
            conferenciaId: c.id,
            codigo: l.codigo,
            origem: l.origem,
            primeiraLeitura: l.primeiraLeitura.toUtc(),
            rssi: Value(l.rssi),
            vezes: l.vezes,
            ordem: ordem,
          ),
      ]),
    );
  }

  @override
  Future<void> descartar(String id) =>
      (_banco.delete(_banco.conferencias)..where((c) => c.id.equals(id))).go();

  @override
  Future<RegistroDeConferencia?> buscar(String id) async {
    final linha = await (_banco.select(
      _banco.conferencias,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    if (linha == null) return null;
    return _registro(linha, (await _leiturasDe([id]))[id] ?? const []);
  }

  @override
  Future<RegistroDeConferencia?> ultimaEmAndamento() async {
    final linha =
        await (_banco.select(_banco.conferencias)
              ..where((c) => c.fim.isNull())
              ..orderBy([(c) => OrderingTerm.desc(c.inicio)])
              ..limit(1))
            .getSingleOrNull();
    if (linha == null) return null;
    return _registro(linha, (await _leiturasDe([linha.id]))[linha.id] ?? []);
  }

  @override
  Stream<List<ConferenciaSalva>> observar() => _observar(null);

  @override
  Stream<ConferenciaSalva?> observarUma(String id) =>
      _observar(id).map((lista) => lista.firstOrNull);

  /// Observa as conferências com o item da fila (LEFT JOIN).
  ///
  /// O `watch` do Drift emite de novo quando uma das tabelas da consulta
  /// muda. As leituras vêm numa 2ª consulta, e por isso a tabela `leituras`
  /// não está no `watch`. Isso funciona porque cada gravação de leituras
  /// também grava a linha da conferência (veja [_gravar]).
  ///
  /// Trade-off: a lista carrega as leituras de todas as conferências. Para
  /// um estudo, com dezenas de conferências, é simples e rápido. Com
  /// milhares, pagine e calcule os números com SQL (`COUNT`).
  Stream<List<ConferenciaSalva>> _observar(String? id) {
    final c = _banco.conferencias;
    final f = _banco.filaDeEnvio;
    final consulta = _banco.select(c).join([
      leftOuterJoin(f, f.conferenciaId.equalsExp(c.id)),
    ])..orderBy([OrderingTerm.desc(c.inicio)]);
    if (id != null) consulta.where(c.id.equals(id));

    return consulta.watch().asyncMap((linhas) async {
      final leituras = await _leiturasDe([
        for (final l in linhas) l.readTable(c).id,
      ]);
      return [
        for (final l in linhas)
          ConferenciaSalva(
            conferencia: _registro(
              l.readTable(c),
              leituras[l.readTable(c).id] ?? const [],
            ),
            envio: switch (l.readTableOrNull(f)) {
              final linha? => _item(linha),
              null => null,
            },
          ),
      ];
    });
  }

  @override
  Future<List<ItemDaFila>> itensDaFila() async =>
      (await _banco.select(_banco.filaDeEnvio).get()).map(_item).toList();

  @override
  Future<void> atualizarEnvio(ItemDaFila item) =>
      (_banco.update(_banco.filaDeEnvio)
            ..where((f) => f.conferenciaId.equals(item.conferenciaId)))
          .write(_linhaDaFila(item));

  Future<Map<String, List<LeituraRegistrada>>> _leiturasDe(
    List<String> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final linhas =
        await (_banco.select(_banco.leituras)
              ..where((l) => l.conferenciaId.isIn(ids))
              ..orderBy([(l) => OrderingTerm.asc(l.ordem)]))
            .get();
    final porConferencia = <String, List<LeituraRegistrada>>{};
    for (final l in linhas) {
      porConferencia
          .putIfAbsent(l.conferenciaId, () => [])
          .add(
            LeituraRegistrada(
              codigo: l.codigo,
              origem: l.origem,
              primeiraLeitura: l.primeiraLeitura,
              rssi: l.rssi,
              vezes: l.vezes,
            ),
          );
    }
    return porConferencia;
  }

  RegistroDeConferencia _registro(
    LinhaDeConferencia linha,
    List<LeituraRegistrada> leituras,
  ) => RegistroDeConferencia(
    id: linha.id,
    codigoDaSala: linha.codigoDaSala,
    nomeDaSala: linha.nomeDaSala,
    operador: linha.operador,
    inicio: linha.inicio,
    fim: linha.fim,
    esperados: linha.esperados,
    leituras: leituras,
  );

  ItemDaFila _item(LinhaDaFila l) => ItemDaFila(
    conferenciaId: l.conferenciaId,
    chaveDeIdempotencia: l.chaveDeIdempotencia,
    estado: l.estado,
    tentativas: l.tentativas,
    proximaTentativaEm: l.proximaTentativaEm,
    criadoEm: l.criadoEm,
    ultimoErro: l.ultimoErro,
  );

  FilaDeEnvioCompanion _linhaDaFila(ItemDaFila i) =>
      FilaDeEnvioCompanion.insert(
        conferenciaId: i.conferenciaId,
        chaveDeIdempotencia: i.chaveDeIdempotencia,
        estado: i.estado,
        tentativas: i.tentativas,
        proximaTentativaEm: i.proximaTentativaEm.toUtc(),
        criadoEm: i.criadoEm.toUtc(),
        ultimoErro: Value(i.ultimoErro),
      );
}
