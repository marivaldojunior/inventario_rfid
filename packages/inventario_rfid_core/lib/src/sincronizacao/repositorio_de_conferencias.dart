import 'dart:async';

import '../conferencia/registro_de_conferencia.dart';
import 'fila_de_envio.dart';

/// Uma conferência salva com o estado do envio, para as telas.
final class ConferenciaSalva {
  const ConferenciaSalva({required this.conferencia, this.envio});

  final RegistroDeConferencia conferencia;

  /// `null` enquanto a conferência está em andamento (ela ainda não entrou na
  /// fila).
  final ItemDaFila? envio;
}

/// Onde o aparelho guarda as conferências e a fila de envio.
///
/// O app usa o Drift (SQLite). Os testes do `_core` e os testes de widget
/// usam o [RepositorioDeConferenciasEmMemoria]. A interface fica no `_core`,
/// sem o Drift, porque o `_core` também compila para o painel web.
abstract interface class RepositorioDeConferencias {
  /// Cria ou substitui uma conferência em andamento (com as leituras).
  Future<void> salvarEmAndamento(RegistroDeConferencia conferencia);

  /// Salva a conferência concluída **e** coloca o [envio] na fila, numa
  /// única transação. Sem a transação, um app fechado entre os 2 passos
  /// deixaria uma conferência concluída que nunca seria enviada.
  Future<void> concluir(RegistroDeConferencia conferencia, ItemDaFila envio);

  /// Apaga uma conferência em andamento (o operador não quis retomar).
  Future<void> descartar(String id);

  Future<RegistroDeConferencia?> buscar(String id);

  /// A conferência em andamento mais recente, para oferecer "retomar".
  Future<RegistroDeConferencia?> ultimaEmAndamento();

  /// Todas as conferências, da mais recente para a mais antiga. O stream
  /// emite de novo a cada mudança.
  Stream<List<ConferenciaSalva>> observar();

  /// Uma conferência e o envio dela. Emite `null` se ela for apagada.
  Stream<ConferenciaSalva?> observarUma(String id);

  /// Todos os itens da fila, em qualquer estado.
  Future<List<ItemDaFila>> itensDaFila();

  /// Salva o novo estado de um item da fila.
  Future<void> atualizarEnvio(ItemDaFila item);
}

/// Repositório em memória para testes. Simples de propósito: um mapa e um
/// stream que emite tudo de novo a cada mudança.
final class RepositorioDeConferenciasEmMemoria
    implements RepositorioDeConferencias {
  final _conferencias = <String, RegistroDeConferencia>{};
  final _fila = <String, ItemDaFila>{};
  final _mudancas = StreamController<void>.broadcast();

  @override
  Future<void> salvarEmAndamento(RegistroDeConferencia conferencia) async {
    _conferencias[conferencia.id] = conferencia;
    _mudancas.add(null);
  }

  @override
  Future<void> concluir(
    RegistroDeConferencia conferencia,
    ItemDaFila envio,
  ) async {
    _conferencias[conferencia.id] = conferencia;
    _fila[conferencia.id] = envio;
    _mudancas.add(null);
  }

  @override
  Future<void> descartar(String id) async {
    _conferencias.remove(id);
    _fila.remove(id);
    _mudancas.add(null);
  }

  @override
  Future<RegistroDeConferencia?> buscar(String id) async => _conferencias[id];

  @override
  Future<RegistroDeConferencia?> ultimaEmAndamento() async => _ordenadas()
      .map((s) => s.conferencia)
      .where((c) => c.estado == EstadoDaConferencia.emAndamento)
      .firstOrNull;

  @override
  Stream<List<ConferenciaSalva>> observar() async* {
    yield _ordenadas();
    yield* _mudancas.stream.map((_) => _ordenadas());
  }

  @override
  Stream<ConferenciaSalva?> observarUma(String id) => observar().map(
    (todas) => todas.where((s) => s.conferencia.id == id).firstOrNull,
  );

  @override
  Future<List<ItemDaFila>> itensDaFila() async => _fila.values.toList();

  @override
  Future<void> atualizarEnvio(ItemDaFila item) async {
    _fila[item.conferenciaId] = item;
    _mudancas.add(null);
  }

  List<ConferenciaSalva> _ordenadas() => [
    for (final c in _conferencias.values)
      ConferenciaSalva(conferencia: c, envio: _fila[c.id]),
  ]..sort((a, b) => b.conferencia.inicio.compareTo(a.conferencia.inicio));

  Future<void> fechar() => _mudancas.close();
}
