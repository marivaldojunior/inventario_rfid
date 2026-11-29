import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';

/// Tela inicial da Fase 0: mostra o próximo passo e prova que a ponte com o
/// Kotlin funciona (consulta do estado do NFC).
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
          Text('App 5 · Fase 0', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'Fase 1 — Domínio e simulador: regra de conferência no _core e um simulador de leituras de tag.',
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
