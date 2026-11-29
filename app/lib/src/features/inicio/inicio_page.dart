import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';
import '../conferencia/conferencia_page.dart';

/// Tela inicial: lista as salas para conferir e mostra o estado do NFC (a
/// ponte com o Kotlin, usada na Fase 2).
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final nfc = ref.watch(estadoNfcProvider);

    return Scaffold(
      appBar: AppBar(title: Text(ref.watch(ambienteProvider).nomeDoApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Salas para conferir', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final sala in salasDeExemplo)
            Card(
              child: ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: Text(sala.nome),
                subtitle: Text('${sala.esperados.length} itens esperados'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConferenciaPage(sala: sala),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Fase 1: as leituras vêm do simulador. A Fase 2 usa a tag NFC da '
            'sala, e a Fase 3 usa o leitor RFID real.',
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
