import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';
import '../conferencia/conferencia_page.dart';
import '../nfc/gravar_tag_page.dart';
import '../nfc/identificar_sala_page.dart';

/// Tela inicial: identifica a sala pela tag NFC, lista as salas para conferir
/// e mostra o estado do NFC.
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final nfc = ref.watch(estadoNfcProvider);
    final salas = ref.watch(salasProvider);
    void abrir(Widget pagina) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => pagina));

    return Scaffold(
      appBar: AppBar(title: Text(ref.watch(ambienteProvider).nomeDoApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () => abrir(const IdentificarSalaPage()),
            icon: const Icon(Icons.nfc),
            label: const Text('Identificar sala pela tag'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => abrir(const GravarTagPage()),
            icon: const Icon(Icons.edit_note),
            label: const Text('Gravar tag da sala'),
          ),
          const SizedBox(height: 24),
          Text('Salas para conferir', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final sala in salas)
            Card(
              child: ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: Text(sala.nome),
                subtitle: Text('${sala.esperados.length} itens esperados'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => abrir(ConferenciaPage(sala: sala)),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Fase 2: a sala vem da tag NFC (ou da lista), e as leituras dos '
            'itens vêm do simulador. A Fase 3 usa o leitor RFID real.',
            style: tema.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.nfc),
              title: const Text('NFC'),
              subtitle: Text(switch (nfc) {
                AsyncData(:final value) => _descricao(value),
                AsyncError() => 'Erro ao consultar o NFC',
                _ => 'Consultando…',
              }),
              trailing: IconButton(
                tooltip: 'Consultar de novo',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(estadoNfcProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _descricao(EstadoNfc estado) => switch (estado) {
    EstadoNfc.indisponivel => 'Este aparelho não tem NFC',
    EstadoNfc.desligado => 'Desligado: ligue nas configurações do Android',
    EstadoNfc.ligado => 'Ligado',
  };
}
