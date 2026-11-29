import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../conferencia/conferencia_page.dart';
import 'identificar_sala_notifier.dart';
import 'mensagens_nfc.dart';

/// "Identificar sala": o operador aproxima o celular da tag NFC na porta, e o
/// app abre a conferência da sala.
class IdentificarSalaPage extends ConsumerWidget {
  const IdentificarSalaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `ref.listen` (e não `watch`) para navegar: a navegação é um efeito, e
    // deve acontecer uma vez por mudança de estado, não a cada build.
    ref.listen(identificarSalaProvider, (_, estado) {
      if (estado is SalaIdentificada) {
        // `pushReplacement`: o "voltar" da conferência volta para o início,
        // e não para esta tela com a leitura desligada.
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ConferenciaPage(sala: estado.sala),
          ),
        );
      }
    });
    final estado = ref.watch(identificarSalaProvider);
    final nfc = ref.watch(estadoNfcProvider).value;
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Identificar sala')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.nfc, size: 96, color: tema.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            'Aproxime a parte de trás do celular da tag NFC na porta da sala.',
            textAlign: TextAlign.center,
            style: tema.textTheme.titleMedium,
          ),
          if (nfc != null && nfc != EstadoNfc.ligado) ...[
            const SizedBox(height: 16),
            _Aviso(
              icone: Icons.warning_amber,
              texto: nfc == EstadoNfc.desligado
                  ? 'O NFC está desligado. Ligue nas configurações do Android.'
                  : 'Este aparelho não tem NFC.',
            ),
          ],
          const SizedBox(height: 16),
          switch (estado) {
            AguardandoTagDaSala() ||
            SalaIdentificada() => const SizedBox.shrink(),
            TagInvalida(:final tag, :final falha) => _Aviso(
              icone: Icons.error_outline,
              texto: '${falha.mensagem}\nUID ${tag.uidHex}',
            ),
            SalaDesconhecida(:final codigo) => _Aviso(
              icone: Icons.help_outline,
              texto:
                  'Tag de sala desconhecida: ${TagDaSala.prefixo}$codigo. '
                  'Confira a lista de salas.',
            ),
          },
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: ListTile(leading: Icon(icone), title: Text(texto)),
  );
}
