import 'dart:async';
import 'dart:math';

import '../conferencia/registro_de_conferencia.dart';
import 'formato_json.dart';

/// Resposta do servidor a um envio.
///
/// Decisão: o adapter classifica a resposta, e não lança exceções para os
/// casos esperados. A fila só precisa saber se tenta de novo ou não:
///
/// - [EnvioAceito]: pronto (também quando o servidor já tinha a chave).
/// - [FalhaTemporaria]: sem rede, tempo esgotado, HTTP 5xx, 408 ou 429.
///   Tenta de novo com backoff.
/// - [FalhaPermanente]: o servidor recusou o conteúdo (HTTP 4xx). Tentar de
///   novo com o mesmo conteúdo não muda a resposta.
sealed class RespostaDoEnvio {
  const RespostaDoEnvio();
}

final class EnvioAceito extends RespostaDoEnvio {
  const EnvioAceito({this.duplicado = false});

  /// O servidor já tinha a chave de idempotência e não criou nada novo.
  final bool duplicado;

  @override
  bool operator ==(Object other) =>
      other is EnvioAceito && other.duplicado == duplicado;

  @override
  int get hashCode => duplicado.hashCode;

  @override
  String toString() => 'EnvioAceito(duplicado: $duplicado)';
}

final class FalhaTemporaria extends RespostaDoEnvio {
  const FalhaTemporaria(this.motivo);

  final String motivo;

  @override
  String toString() => 'FalhaTemporaria($motivo)';
}

final class FalhaPermanente extends RespostaDoEnvio {
  const FalhaPermanente(this.motivo);

  final String motivo;

  @override
  String toString() => 'FalhaPermanente($motivo)';
}

/// O servidor que recebe as conferências concluídas.
///
/// Ainda não existe um backend real (ADR 0004). O flavor `dev` usa o
/// [ServidorDeConferenciasFake]. O app tem um adapter HTTP pronto atrás desta
/// interface.
abstract interface class ServidorDeConferencias {
  /// Envia a [conferencia] com a [chaveDeIdempotencia].
  ///
  /// O contrato: o servidor guarda a chave. Um segundo envio com a mesma
  /// chave devolve `EnvioAceito(duplicado: true)` e não cria outra
  /// conferência.
  Future<RespostaDoEnvio> enviar({
    required String chaveDeIdempotencia,
    required RegistroDeConferencia conferencia,
  });
}

/// O que o [ServidorDeConferenciasFake] faz num envio.
enum ComportamentoDoServidor {
  /// Guarda a conferência e responde que aceitou.
  aceitar,

  /// Responde com uma falha temporária (como um HTTP 503).
  falhar,

  /// Nunca responde. Quem chama precisa de um tempo limite.
  travar,

  /// Guarda a conferência, mas a resposta "se perde": quem chama recebe uma
  /// falha temporária. O próximo envio com a mesma chave volta como
  /// duplicado. É o caso que a chave de idempotência resolve.
  perderResposta,

  /// Recusa o conteúdo (como um HTTP 422).
  recusar,
}

/// Servidor falso, em memória, com latência e falhas configuráveis.
///
/// Ele implementa a idempotência como um servidor real faria: guarda o JSON
/// por chave, responde "duplicado" para uma chave conhecida e recusa uma
/// chave conhecida com outro conteúdo. A última regra segue o rascunho da
/// IETF "The Idempotency-Key HTTP Header Field"
/// (draft-ietf-httpapi-idempotency-key-header), que pede HTTP 422 nesse caso.
///
/// Os comportamentos vêm do [roteiro] (para testes determinísticos) e, com o
/// roteiro vazio, de um sorteio com as chances configuradas.
final class ServidorDeConferenciasFake implements ServidorDeConferencias {
  ServidorDeConferenciasFake({
    this.latencia = Duration.zero,
    this.chanceDeFalha = 0,
    this.chanceDeTimeout = 0,
    this.chanceDeRespostaPerdida = 0,
    int? semente,
  }) : assert(chanceDeFalha + chanceDeTimeout + chanceDeRespostaPerdida <= 1),
       _random = Random(semente);

  final Duration latencia;
  final double chanceDeFalha;
  final double chanceDeTimeout;
  final double chanceDeRespostaPerdida;

  /// Os próximos comportamentos, em ordem. Tem prioridade sobre o sorteio.
  final roteiro = <ComportamentoDoServidor>[];

  final Random _random;
  final _recebidas = <String, String>{};
  var _chamadas = 0;

  /// Total de chamadas a [enviar], com as repetidas.
  int get chamadas => _chamadas;

  /// As conferências guardadas, por chave de idempotência. Cada chave
  /// aparece uma vez, mesmo com envios repetidos.
  Map<String, RegistroDeConferencia> get recebidas => {
    for (final MapEntry(:key, :value) in _recebidas.entries)
      key: decodificarConferenciaDeTexto(value).valorOuNull!,
  };

  @override
  Future<RespostaDoEnvio> enviar({
    required String chaveDeIdempotencia,
    required RegistroDeConferencia conferencia,
  }) async {
    _chamadas++;
    final comportamento = roteiro.isNotEmpty ? roteiro.removeAt(0) : _sortear();
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);

    switch (comportamento) {
      case ComportamentoDoServidor.travar:
        return Completer<RespostaDoEnvio>().future;
      case ComportamentoDoServidor.falhar:
        return const FalhaTemporaria('HTTP 503 (simulado)');
      case ComportamentoDoServidor.recusar:
        return const FalhaPermanente('HTTP 422 (simulado)');
      case ComportamentoDoServidor.aceitar:
      case ComportamentoDoServidor.perderResposta:
        // O servidor recebe o JSON, e não o objeto: o envio falso também
        // passa pelo formato versionado.
        final corpo = codificarConferenciaEmTexto(conferencia);
        final anterior = _recebidas[chaveDeIdempotencia];
        if (anterior != null && anterior != corpo) {
          return const FalhaPermanente(
            'HTTP 422: chave de idempotência usada com outro conteúdo',
          );
        }
        _recebidas[chaveDeIdempotencia] = corpo;
        if (comportamento == ComportamentoDoServidor.perderResposta) {
          return const FalhaTemporaria('Resposta perdida (simulado)');
        }
        return EnvioAceito(duplicado: anterior != null);
    }
  }

  ComportamentoDoServidor _sortear() {
    var sorteio = _random.nextDouble();
    if ((sorteio -= chanceDeTimeout) < 0) return ComportamentoDoServidor.travar;
    if ((sorteio -= chanceDeFalha) < 0) return ComportamentoDoServidor.falhar;
    if ((sorteio -= chanceDeRespostaPerdida) < 0) {
      return ComportamentoDoServidor.perderResposta;
    }
    return ComportamentoDoServidor.aceitar;
  }
}
