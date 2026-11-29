import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../conferencia/conferencia_notifier.dart';
import '../conferencia/conferencia_page.dart';

/// Identifica a sala por um QR Code na porta, como alternativa à tag NFC.
///
/// O QR Code usa o **mesmo conteúdo** da tag NFC (`sala:101`), e a leitura usa
/// o mesmo `TagDaSala.ler` do `_core`. Uma regra só serve para os 2 meios: um
/// aparelho sem NFC usa o QR Code, e as etiquetas impressas custam menos que
/// tags NFC.
class IdentificarSalaPorQrPage extends ConsumerStatefulWidget {
  const IdentificarSalaPorQrPage({super.key});

  @override
  ConsumerState<IdentificarSalaPorQrPage> createState() =>
      _IdentificarSalaPorQrPageState();
}

class _IdentificarSalaPorQrPageState
    extends ConsumerState<IdentificarSalaPorQrPage> {
  late final LeitorDeTags _leitor;
  StreamSubscription<List<LeituraDeTag>>? _assinatura;
  String? _mensagem;

  /// Evita abrir a conferência 2 vezes se 2 leituras chegarem juntas.
  var _abriu = false;

  @override
  void initState() {
    super.initState();
    _leitor = ref.read(leitorDaCameraProvider);
    _assinatura = _leitor.lotes.listen(_aoLer);
    unawaited(_leitor.iniciar());
  }

  @override
  void dispose() {
    unawaited(_assinatura?.cancel());
    unawaited(_leitor.parar());
    super.dispose();
  }

  void _aoLer(List<LeituraDeTag> lote) {
    if (_abriu) return;
    for (final leitura in lote) {
      switch (TagDaSala.ler(leitura.codigo)) {
        case Sucesso(valor: final tag):
          final sala = salaPorCodigo(ref.read(salasProvider), tag.codigo);
          if (sala == null) {
            setState(
              () => _mensagem = 'A sala ${tag.codigo} não está na lista.',
            );
            continue;
          }
          _abriu = true;
          // `pushReplacement`: o "voltar" da conferência volta para o início,
          // e não para esta tela de leitura.
          unawaited(
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => ConferenciaPage(sala: sala),
              ),
            ),
          );
          return;
        case Falha():
          setState(
            () => _mensagem =
                'Este código não é de uma sala: "${leitura.codigo}".',
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Identificar sala por QR Code')),
      body: Column(
        children: [
          SizedBox(
            height: 300,
            width: double.infinity,
            child: ref.watch(previewDaCameraProvider),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aponte a câmera para o QR Code da porta da sala. '
                  'O conteúdo esperado é sala:<código>, por exemplo sala:101.',
                  style: tema.textTheme.bodyLarge,
                ),
                if (_mensagem != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _mensagem!,
                    style: TextStyle(color: tema.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
