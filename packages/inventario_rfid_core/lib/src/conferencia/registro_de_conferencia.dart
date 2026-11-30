import '../leitura/leitor_de_tags.dart';
import 'conferencia.dart';

/// Estado de uma conferência salva.
enum EstadoDaConferencia {
  /// A leitura ainda não terminou. O app oferece "retomar" ao abrir.
  emAndamento,

  /// O operador concluiu a conferência. Ela entra na fila de envio.
  concluida,
}

/// O primeiro registro de um código numa conferência.
///
/// Decisão: o registro guarda **uma linha por código**, com a primeira
/// leitura e o número de vezes ([vezes]). Ele não guarda cada leitura crua.
/// Um leitor RFID lê a mesma tag centenas de vezes: com uma linha por leitura,
/// o banco e o JSON cresceriam sem trazer informação nova. O total de leituras
/// continua certo, porque é a soma de [vezes].
final class LeituraRegistrada {
  const LeituraRegistrada({
    required this.codigo,
    required this.origem,
    required this.primeiraLeitura,
    this.rssi,
    this.vezes = 1,
  }) : assert(vezes >= 1);

  final String codigo;

  /// Origem da **primeira** leitura. Um código lido pelo RFID e depois pela
  /// câmera fica com a origem `rfid`.
  final OrigemDaTag origem;

  final DateTime primeiraLeitura;

  /// RSSI da primeira leitura, em dBm (só no RFID).
  final int? rssi;

  /// Quantas vezes o código foi lido na conferência.
  final int vezes;

  @override
  bool operator ==(Object other) =>
      other is LeituraRegistrada &&
      other.codigo == codigo &&
      other.origem == origem &&
      other.primeiraLeitura == primeiraLeitura &&
      other.rssi == rssi &&
      other.vezes == vezes;

  @override
  int get hashCode => Object.hash(codigo, origem, primeiraLeitura, rssi, vezes);

  @override
  String toString() => 'LeituraRegistrada($codigo, ${origem.name}, x$vezes)';
}

/// Uma conferência salva no aparelho: em andamento ou concluída.
///
/// É o modelo que vai para o banco local, para o JSON do envio e para o
/// painel web (Fase 5). Os números da conferência (lidos, faltando, sobrando)
/// não ficam guardados: [resultado] calcula os números a partir dos
/// [esperados] e das [leituras], com a mesma regra da `SessaoDeConferencia`.
/// Assim, os números nunca ficam diferentes dos dados.
final class RegistroDeConferencia {
  const RegistroDeConferencia({
    required this.id,
    required this.codigoDaSala,
    required this.nomeDaSala,
    required this.inicio,
    required this.esperados,
    required this.leituras,
    this.operador,
    this.fim,
  });

  /// UUID gerado no aparelho (`gerarUuidV4`). O aparelho cria a conferência
  /// sem rede, então o id não pode vir do servidor.
  final String id;

  /// Código da sala (o mesmo da tag NFC e do QR Code).
  final String codigoDaSala;

  /// Nome da sala no momento da conferência. O nome pode mudar depois; o
  /// registro guarda o nome que o operador viu.
  final String nomeDaSala;

  /// O app ainda não tem login. O campo já existe no formato para o painel
  /// web não precisar de uma versão nova do JSON quando o login chegar.
  final String? operador;

  final DateTime inicio;

  /// `null` enquanto a conferência está em andamento.
  final DateTime? fim;

  final Set<String> esperados;

  /// Uma entrada por código, na ordem da primeira leitura.
  final List<LeituraRegistrada> leituras;

  EstadoDaConferencia get estado => fim == null
      ? EstadoDaConferencia.emAndamento
      : EstadoDaConferencia.concluida;

  /// Soma das leituras, com as repetidas.
  int get totalDeLeituras => leituras.fold(0, (soma, l) => soma + l.vezes);

  ResultadoConferencia get resultado =>
      conferir(esperados: esperados, lidos: leituras.map((l) => l.codigo));

  /// Uma cópia concluída em [fim].
  RegistroDeConferencia concluir(DateTime fim) => RegistroDeConferencia(
    id: id,
    codigoDaSala: codigoDaSala,
    nomeDaSala: nomeDaSala,
    operador: operador,
    inicio: inicio,
    fim: fim,
    esperados: esperados,
    leituras: leituras,
  );

  @override
  String toString() =>
      'RegistroDeConferencia($id, sala $codigoDaSala, ${estado.name})';
}
