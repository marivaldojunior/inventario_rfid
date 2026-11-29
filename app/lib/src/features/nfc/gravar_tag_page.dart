import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../conferencia/conferencia_notifier.dart';
import 'gravar_tag_notifier.dart';
import 'mensagens_nfc.dart';

/// "Gravar tag da sala": o operador escolhe a sala e grava `sala:<código>`
/// numa tag NFC, para colar na porta.
class GravarTagPage extends ConsumerStatefulWidget {
  const GravarTagPage({super.key});

  @override
  ConsumerState<GravarTagPage> createState() => _GravarTagPageState();
}

class _GravarTagPageState extends ConsumerState<GravarTagPage> {
  // A sala escolhida é estado só da tela (não sobrevive à tela): fica no
  // State, e não num provider.
  Sala? _escolhida;

  @override
  Widget build(BuildContext context) {
    final salas = ref.watch(salasProvider);
    final estado = ref.watch(gravarTagProvider);
    final notifier = ref.read(gravarTagProvider.notifier);
    final aguardando = estado is AguardandoTagParaGravar;
    final escolhida = _escolhida;

    return Scaffold(
      appBar: AppBar(title: const Text('Gravar tag da sala')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Escolha a sala',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final sala in salas)
            Card(
              child: ListTile(
                enabled: !aguardando,
                selected: sala == escolhida,
                leading: Icon(
                  sala == escolhida
                      ? Icons.check_circle
                      : Icons.meeting_room_outlined,
                ),
                title: Text(sala.nome),
                subtitle: Text('${TagDaSala.prefixo}${sala.codigo}'),
                onTap: () => setState(() => _escolhida = sala),
              ),
            ),
          const SizedBox(height: 16),
          if (aguardando)
            Card(
              child: ListTile(
                leading: const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                title: Text('Aproxime a tag para gravar ${estado.sala.nome}'),
                subtitle: const Text('Segure o celular parado até o fim.'),
                trailing: TextButton(
                  onPressed: notifier.cancelar,
                  child: const Text('Cancelar'),
                ),
              ),
            )
          else
            FilledButton.icon(
              onPressed: escolhida == null
                  ? null
                  : () => notifier.gravar(escolhida),
              icon: const Icon(Icons.edit_note),
              label: const Text('Gravar na tag'),
            ),
          const SizedBox(height: 16),
          switch (estado) {
            TagGravada(:final sala, :final uid) => Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.check),
                title: Text('Tag gravada: ${TagDaSala.prefixo}${sala.codigo}'),
                subtitle: Text('UID ${uidEmHex(uid)}'),
              ),
            ),
            GravacaoFalhou(:final falha) => Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(falha.mensagem),
              ),
            ),
            GravacaoOciosa() ||
            AguardandoTagParaGravar() => const SizedBox.shrink(),
          },
        ],
      ),
    );
  }
}
