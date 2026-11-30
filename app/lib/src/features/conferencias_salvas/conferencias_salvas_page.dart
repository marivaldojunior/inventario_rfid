import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../sincronizacao/sincronizacao_notifier.dart';
import 'apresentacao.dart';
import 'detalhe_da_conferencia_page.dart';

/// As conferências salvas no aparelho, com o estado do envio, e o botão
/// "sincronizar agora".
class ConferenciasSalvasPage extends ConsumerWidget {
  const ConferenciasSalvasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salvas = ref.watch(conferenciasSalvasProvider);
    final sincronizacao = ref.watch(sincronizacaoProvider);

    Future<void> sincronizarAgora() async {
      final mensageiro = ScaffoldMessenger.of(context);
      final relatorio = await ref
          .read(sincronizacaoProvider.notifier)
          .sincronizar(forcar: true);
      mensageiro.showSnackBar(
        SnackBar(content: Text(resumirSincronizacao(relatorio))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conferências salvas'),
        bottom: sincronizacao.sincronizando
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: sincronizacao.sincronizando ? null : sincronizarAgora,
        icon: const Icon(Icons.sync),
        label: const Text('Sincronizar agora'),
      ),
      body: switch (salvas) {
        AsyncData(:final value) when value.isEmpty => const Center(
          child: Text('Nenhuma conferência salva.'),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
          children: [
            if (!sincronizacao.temRede)
              const ListTile(
                leading: Icon(Icons.cloud_off),
                title: Text('Sem rede'),
                subtitle: Text(
                  'As conferências ficam salvas no aparelho. O envio volta '
                  'sozinho quando a rede voltar.',
                ),
              ),
            for (final salva in value) _ItemDaLista(salva),
          ],
        ),
        AsyncError(:final error) => Center(
          child: Text('Erro ao ler o banco local: $error'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// O texto do SnackBar depois do botão "sincronizar agora".
String resumirSincronizacao(RelatorioDaSincronizacao? r) {
  if (r == null) return 'Erro na sincronização. Tente de novo.';
  if (r.enviadas == 0 &&
      r.pendentes == 0 &&
      r.falhasTemporarias == 0 &&
      r.falhasPermanentes == 0) {
    return 'Nada para enviar.';
  }
  return 'Enviadas: ${r.enviadas}. Na fila: ${r.pendentes}. '
      'Falharam: ${r.falhasPermanentes}.';
}

class _ItemDaLista extends StatelessWidget {
  const _ItemDaLista(this.salva);

  final ConferenciaSalva salva;

  @override
  Widget build(BuildContext context) {
    final c = salva.conferencia;
    final r = c.resultado;
    return Card(
      child: ListTile(
        title: Text(c.nomeDaSala),
        subtitle: Text(
          '${formatarDataHora(c.inicio)}\n'
          '${r.encontrados.length}/${c.esperados.length} encontrados · '
          '${r.faltando.length} faltando · ${r.sobrando.length} sobrando',
        ),
        isThreeLine: true,
        trailing: EtiquetaDoEnvio(salva.envio),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DetalheDaConferenciaPage(id: c.id),
          ),
        ),
      ),
    );
  }
}
