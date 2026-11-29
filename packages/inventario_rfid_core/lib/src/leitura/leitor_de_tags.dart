import 'dart:async';
import 'dart:math';

/// De onde veio a leitura de uma tag.
enum OrigemDaTag { rfid, codigoDeBarras, nfc }

/// Uma leitura de tag: o código (EPC no RFID, conteúdo no código de barras)
/// e quando ela aconteceu.
final class LeituraDeTag {
  const LeituraDeTag({
    required this.codigo,
    required this.origem,
    required this.dataHora,
    this.rssi,
  });

  /// EPC (RFID UHF) ou conteúdo do código de barras.
  final String codigo;
  final OrigemDaTag origem;
  final DateTime dataHora;

  /// Força do sinal em dBm (só no RFID). Um valor mais alto (mais perto de 0)
  /// indica uma tag mais perto da antena. A Fase 3 usa o RSSI para localizar
  /// tags.
  final int? rssi;
}

/// Leitor de tags: o coletor RFID real (Fase 3) ou o [SimuladorDeLeitor].
///
/// Decisão: a interface entrega **lotes** (`List<LeituraDeTag>`), e não uma
/// leitura por evento. Um leitor RFID UHF lê centenas de tags por segundo, e
/// cada evento do `EventChannel` tem um custo fixo de serialização e de troca
/// de thread. Com lotes desde a Fase 1, o simulador e o leitor real têm o
/// mesmo contrato, e a UI não muda quando o leitor real chegar.
abstract interface class LeitorDeTags {
  Stream<List<LeituraDeTag>> get lotes;

  Future<void> iniciar();

  Future<void> parar();
}

/// Simulador de leitor RFID para desenvolver e testar sem coletor Zebra.
///
/// Ele imita 2 comportamentos do RFID real que a conferência precisa tratar:
///
/// 1. **Leituras repetidas:** a antena lê a mesma tag muitas vezes enquanto
///    ela está no campo. A conferência conta cada código uma vez.
/// 2. **Ordem aleatória:** as tags não chegam na ordem da lista.
///
/// Com a mesma [semente], a sequência é sempre igual: os testes ficam
/// determinísticos.
final class SimuladorDeLeitor implements LeitorDeTags {
  SimuladorDeLeitor({
    required List<String> presentes,
    this.intervalo = const Duration(milliseconds: 250),
    this.tamanhoDoLote = 4,
    this.chanceDeRepeticao = 0.35,
    int? semente,
    DateTime Function()? agora,
  }) : _naoLidas = [...presentes],
       _random = Random(semente),
       _agora = agora ?? DateTime.now;

  final Duration intervalo;
  final int tamanhoDoLote;

  /// Chance (0 a 1) de cada leitura do lote repetir uma tag já lida.
  final double chanceDeRepeticao;

  final List<String> _naoLidas;
  final _jaLidas = <String>[];
  final Random _random;
  final DateTime Function() _agora;
  final _controller = StreamController<List<LeituraDeTag>>.broadcast();
  Timer? _timer;

  @override
  Stream<List<LeituraDeTag>> get lotes => _controller.stream;

  bool get lendo => _timer != null;

  @override
  Future<void> iniciar() async {
    _timer ??= Timer.periodic(intervalo, (_) => emitirLote());
  }

  @override
  Future<void> parar() async {
    _timer?.cancel();
    _timer = null;
  }

  /// Gera e emite um lote agora. Os testes chamam este método direto, sem
  /// esperar o timer.
  void emitirLote() {
    final lote = <LeituraDeTag>[];
    for (var i = 0; i < tamanhoDoLote; i++) {
      final repetir =
          _jaLidas.isNotEmpty &&
          (_naoLidas.isEmpty || _random.nextDouble() < chanceDeRepeticao);
      final String codigo;
      if (repetir) {
        codigo = _jaLidas[_random.nextInt(_jaLidas.length)];
      } else if (_naoLidas.isNotEmpty) {
        codigo = _naoLidas.removeAt(_random.nextInt(_naoLidas.length));
        _jaLidas.add(codigo);
      } else {
        break; // Nenhuma tag no campo.
      }
      lote.add(
        LeituraDeTag(
          codigo: codigo,
          origem: OrigemDaTag.rfid,
          dataHora: _agora(),
          rssi: -40 - _random.nextInt(30),
        ),
      );
    }
    if (lote.isNotEmpty && !_controller.isClosed) _controller.add(lote);
  }

  Future<void> fechar() async {
    await parar();
    await _controller.close();
  }
}
