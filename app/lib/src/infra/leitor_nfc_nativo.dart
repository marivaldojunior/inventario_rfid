import 'dart:developer';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';

/// Adaptador entre o plugin nativo e a interface do `_core`. É o único lugar
/// do app que conhece os tipos gerados pelo Pigeon (`...Msg`).
final class LeitorNfcNativo implements LeitorNfc {
  LeitorNfcNativo({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;

  @override
  Future<EstadoNfc> estado() async => switch (await _plataforma.estadoNfc()) {
    EstadoNfcMsg.indisponivel => EstadoNfc.indisponivel,
    EstadoNfcMsg.desligado => EstadoNfc.desligado,
    EstadoNfcMsg.ligado => EstadoNfc.ligado,
  };

  @override
  Stream<TagNfcLida> get tags => _plataforma.tagsNfc.map(
    (msg) => TagNfcLida(
      uid: msg.uid,
      dataHora: DateTime.fromMillisecondsSinceEpoch(msg.timestampMs),
      payloadTexto: msg.payloadTexto,
      tecnologias: msg.tecnologias,
    ),
  );

  @override
  Future<void> iniciarLeitura() => _plataforma.iniciarLeituraNfc();

  @override
  Future<void> pararLeitura() => _plataforma.pararLeituraNfc();

  /// O Dart codifica o registro Text (regra testada no `_core`), e o Kotlin
  /// só grava os bytes.
  @override
  Future<Resultado<List<int>, FalhaGravacao>> gravarTexto(String texto) async {
    final resultado = await _plataforma.gravarNaProximaTag(
      codificarTextoNdef(texto),
    );
    final erro = resultado.erro;
    if (erro == null) return Sucesso(resultado.uid ?? const []);
    // O detalhe é técnico (mensagem da exceção no Kotlin): vai para o log,
    // e a tela mostra uma mensagem a partir do enum.
    log('Gravação NFC: ${erro.name} — ${resultado.detalhe}', name: 'nfc');
    return Falha(_falha(erro));
  }

  @override
  Future<void> cancelarGravacao() => _plataforma.cancelarGravacao();

  static FalhaGravacao _falha(ErroGravacaoMsg erro) => switch (erro) {
    ErroGravacaoMsg.nfcIndisponivel => FalhaGravacao.nfcIndisponivel,
    ErroGravacaoMsg.nfcDesligado => FalhaGravacao.nfcDesligado,
    ErroGravacaoMsg.tagIncompativel => FalhaGravacao.tagIncompativel,
    ErroGravacaoMsg.somenteLeitura => FalhaGravacao.somenteLeitura,
    ErroGravacaoMsg.semEspaco => FalhaGravacao.semEspaco,
    ErroGravacaoMsg.tagPerdida => FalhaGravacao.tagPerdida,
    ErroGravacaoMsg.falhaDeComunicacao => FalhaGravacao.falhaDeComunicacao,
    ErroGravacaoMsg.cancelada => FalhaGravacao.cancelada,
  };
}
