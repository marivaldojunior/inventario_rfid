import 'package:inventario_rfid_core/inventario_rfid_core.dart';

/// Textos para o operador. Ficam no app (e não no `_core`) porque são texto de
/// UI: o domínio entrega só o enum.
extension MensagemFalhaTagDaSala on FalhaTagDaSala {
  String get mensagem => switch (this) {
    FalhaTagDaSala.semTexto =>
      'A tag está vazia. Grave a tag na tela "Gravar tag da sala".',
    FalhaTagDaSala.textoIlegivel => 'O texto da tag está corrompido.',
    FalhaTagDaSala.outroFormato =>
      'Esta tag não é de uma sala: o texto não começa com "sala:".',
    FalhaTagDaSala.codigoInvalido => 'O código da sala na tag é inválido.',
  };
}

extension MensagemFalhaGravacao on FalhaGravacao {
  String get mensagem => switch (this) {
    FalhaGravacao.nfcIndisponivel => 'Este aparelho não tem NFC.',
    FalhaGravacao.nfcDesligado =>
      'O NFC está desligado. Ligue nas configurações do Android.',
    FalhaGravacao.tagIncompativel =>
      'Esta tag não aceita NDEF. Use uma tag NTAG213, NTAG215 ou NTAG216.',
    FalhaGravacao.somenteLeitura => 'Esta tag está bloqueada para gravação.',
    FalhaGravacao.semEspaco => 'O texto não cabe na memória desta tag.',
    FalhaGravacao.tagPerdida =>
      'A tag saiu do campo antes do fim. Segure o celular parado na tag e '
          'tente de novo.',
    FalhaGravacao.falhaDeComunicacao =>
      'Erro de comunicação com a tag. Tente de novo.',
    FalhaGravacao.cancelada => 'Gravação cancelada.',
  };
}
