import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../dominio/filtro_de_conferencias.dart';

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// `dd/mm/aaaa`, no fuso do navegador.
String formatarData(DateTime d) {
  final local = d.toLocal();
  return '${_doisDigitos(local.day)}/${_doisDigitos(local.month)}/'
      '${local.year}';
}

/// `dd/mm/aaaa hh:mm`, no fuso do navegador.
///
/// O JSON traz as datas em UTC. O `toLocal` usa o fuso do navegador de quem
/// abre o painel, que pode ser diferente do fuso do aparelho que conferiu.
String formatarDataHora(DateTime d) {
  final local = d.toLocal();
  return '${formatarData(local)} '
      '${_doisDigitos(local.hour)}:${_doisDigitos(local.minute)}';
}

String nomeDoEstado(EstadoDaConferencia e) => switch (e) {
  EstadoDaConferencia.emAndamento => 'Em andamento',
  EstadoDaConferencia.concluida => 'Concluída',
};

String nomeDaSituacao(Situacao s) => switch (s) {
  Situacao.semDivergencia => 'Sem divergência',
  Situacao.comDivergencia => 'Com divergência',
};

String nomeDaOrigem(OrigemDaTag o) => switch (o) {
  OrigemDaTag.rfid => 'RFID',
  OrigemDaTag.codigoDeBarras => 'Código de barras',
  OrigemDaTag.nfc => 'NFC',
};

/// O motivo de um registro ignorado, numa frase curta.
String descreverErro(ErroDeFormato erro) => switch (erro) {
  VersaoNaoSuportada(:final versao) =>
    'formato $versao, mais novo que este painel',
  CampoInvalido(:final campo) => 'campo "$campo" inválido',
};
