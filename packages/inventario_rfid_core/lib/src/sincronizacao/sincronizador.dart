import 'dart:async';
import 'dart:math';

import '../conferencia/registro_de_conferencia.dart';
import 'fila_de_envio.dart';
import 'repositorio_de_conferencias.dart';
import 'servidor_de_conferencias.dart';

/// O resultado de uma rodada de sincronização.
final class RelatorioDaSincronizacao {
  const RelatorioDaSincronizacao({
    this.enviadas = 0,
    this.duplicadas = 0,
    this.falhasTemporarias = 0,
    this.falhasPermanentes = 0,
    this.pendentes = 0,
    this.proximaTentativaEm,
  });

  /// Aceitas pelo servidor nesta rodada (com as duplicadas).
  final int enviadas;

  /// Aceitas como duplicadas: o servidor já tinha a chave.
  final int duplicadas;

  final int falhasTemporarias;
  final int falhasPermanentes;

  /// Itens que ainda esperam na fila (estado pendente).
  final int pendentes;

  /// A hora da próxima tentativa mais cedo, para o worker agendar um timer.
  final DateTime? proximaTentativaEm;

  @override
  String toString() =>
      'RelatorioDaSincronizacao(enviadas: $enviadas, duplicadas: $duplicadas, '
      'temporárias: $falhasTemporarias, permanentes: $falhasPermanentes, '
      'pendentes: $pendentes)';
}

/// Envia os itens prontos da fila ao servidor e salva cada novo estado.
///
/// O sincronizador não sabe **quando** rodar. O worker do app decide (rede
/// de volta, timer do backoff, botão "sincronizar agora"). Assim, o mesmo
/// código serve para um worker em segundo plano no futuro (ADR 0004).
final class Sincronizador {
  Sincronizador({
    required this.repositorio,
    required this.servidor,
    this.politica = const PoliticaDeReenvio(),
    this.tempoLimite = const Duration(seconds: 20),
    DateTime Function()? agora,
    Random? random,
  }) : _agora = agora ?? DateTime.now,
       _random = random ?? Random();

  final RepositorioDeConferencias repositorio;
  final ServidorDeConferencias servidor;
  final PoliticaDeReenvio politica;

  /// Tempo máximo de um envio. Um servidor que não responde (ou uma rede que
  /// "engole" os pacotes) prenderia o item em "enviando" sem este limite.
  final Duration tempoLimite;

  final DateTime Function() _agora;
  final Random _random;
  Future<RelatorioDaSincronizacao>? _rodando;

  /// `true` durante uma rodada.
  bool get sincronizando => _rodando != null;

  /// Roda uma rodada. Com [forcar], ignora a espera do backoff e tira os
  /// itens do estado "falhou" (o botão "sincronizar agora").
  ///
  /// Só uma rodada roda por vez: o retorno da rede, o timer e o botão podem
  /// disparar juntos. Uma chamada sem [forcar] durante uma rodada recebe a
  /// mesma rodada. Uma chamada com [forcar] espera a rodada atual e roda
  /// outra, para o botão nunca ser ignorado.
  Future<RelatorioDaSincronizacao> sincronizar({bool forcar = false}) async {
    while (_rodando != null) {
      final rodando = _rodando!;
      if (!forcar) return rodando;
      await rodando.then((_) {}, onError: (_) {});
    }
    final rodada = _rodada(forcar: forcar);
    _rodando = rodada;
    try {
      return await rodada;
    } finally {
      if (identical(_rodando, rodada)) _rodando = null;
    }
  }

  Future<RelatorioDaSincronizacao> _rodada({required bool forcar}) async {
    final inicio = _agora();
    for (final item in await repositorio.itensDaFila()) {
      // Só esta instância envia, e uma rodada por vez. Então um item
      // "enviando" no início da rodada é de um envio que o app não viu
      // terminar (o processo morreu). Armadilha: com um 2º isolate enviando
      // (um worker em segundo plano), esta regra fica errada (ADR 0004).
      if (item.estado == EstadoDoEnvio.enviando) {
        await repositorio.atualizarEnvio(item.envioInterrompido(inicio));
      } else if (forcar) {
        final novo = item.reenviarAgora(inicio);
        if (novo != item) await repositorio.atualizarEnvio(novo);
      }
    }

    var enviadas = 0, duplicadas = 0, temporarias = 0, permanentes = 0;
    final prontos =
        (await repositorio.itensDaFila())
            .where((i) => i.prontoParaEnviar(inicio))
            .toList()
          ..sort((a, b) => a.criadoEm.compareTo(b.criadoEm));

    // Um envio por vez, na ordem da fila. Envios em paralelo terminariam
    // antes, mas um servidor com problema receberia uma rajada.
    for (final pronto in prontos) {
      final conferencia = await repositorio.buscar(pronto.conferenciaId);
      var item = pronto.iniciarEnvio();
      await repositorio.atualizarEnvio(item);
      if (conferencia == null) {
        permanentes++;
        await repositorio.atualizarEnvio(
          item.falhaPermanente('Conferência não encontrada no aparelho'),
        );
        continue;
      }

      final resposta = await _enviar(item, conferencia);
      item = switch (resposta) {
        EnvioAceito() => item.aceito(),
        FalhaTemporaria(:final motivo) => item.falhaTemporaria(
          erro: motivo,
          agora: _agora(),
          politica: politica,
          random: _random,
        ),
        FalhaPermanente(:final motivo) => item.falhaPermanente(motivo),
      };
      switch (resposta) {
        case EnvioAceito(:final duplicado):
          enviadas++;
          if (duplicado) duplicadas++;
        case FalhaTemporaria():
          // Uma falha temporária na última tentativa termina em "falhou".
          if (item.estado == EstadoDoEnvio.falhou) {
            permanentes++;
          } else {
            temporarias++;
          }
        case FalhaPermanente():
          permanentes++;
      }
      await repositorio.atualizarEnvio(item);
    }

    final pendentes = (await repositorio.itensDaFila())
        .where((i) => i.estado == EstadoDoEnvio.pendente)
        .toList();
    return RelatorioDaSincronizacao(
      enviadas: enviadas,
      duplicadas: duplicadas,
      falhasTemporarias: temporarias,
      falhasPermanentes: permanentes,
      pendentes: pendentes.length,
      proximaTentativaEm: pendentes
          .map((i) => i.proximaTentativaEm)
          .fold<DateTime?>(
            null,
            (menor, d) => menor == null || d.isBefore(menor) ? d : menor,
          ),
    );
  }

  Future<RespostaDoEnvio> _enviar(
    ItemDaFila item,
    RegistroDeConferencia conferencia,
  ) async {
    try {
      return await servidor
          .enviar(
            chaveDeIdempotencia: item.chaveDeIdempotencia,
            conferencia: conferencia,
          )
          .timeout(tempoLimite);
    } on TimeoutException {
      return FalhaTemporaria('Tempo esgotado (${tempoLimite.inSeconds} s)');
    } catch (e) {
      // Um adapter com bug não pode prender o item em "enviando".
      return FalhaTemporaria('Erro inesperado: $e');
    }
  }
}
