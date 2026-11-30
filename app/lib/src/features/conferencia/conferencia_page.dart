import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'conferencia_notifier.dart';

/// Conferência de uma sala: progresso, números e listas de faltando e
/// sobrando, atualizados a cada lote de leituras.
class ConferenciaPage extends ConsumerWidget {
  const ConferenciaPage({super.key, required this.sala});

  final Sala sala;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(conferenciaProvider);
    final notifier = ref.read(conferenciaProvider.notifier);
    final tema = Theme.of(context);

    // A página só mostra a conferência da própria sala.
    final daSala = estado?.sala == sala ? estado : null;

    Future<void> concluir() async {
      // Pega o messenger antes do `await`: depois do `pop`, o `context`
      // desta tela não vale mais.
      final mensageiro = ScaffoldMessenger.of(context);
      final navegador = Navigator.of(context);
      final concluida = await notifier.concluir();
      if (concluida == null) return;
      mensageiro.showSnackBar(
        const SnackBar(
          content: Text('Conferência salva. O envio está na fila.'),
        ),
      );
      if (navegador.canPop()) navegador.pop();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(sala.nome),
        actions: [
          if (daSala != null)
            TextButton.icon(
              onPressed: concluir,
              icon: const Icon(Icons.check),
              label: const Text('Concluir'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: switch (daSala) {
          null => () => notifier.iniciar(sala),
          EstadoConferencia(lendo: true) => notifier.parar,
          EstadoConferencia(lendo: false) => notifier.continuar,
        },
        icon: Icon(daSala?.lendo == true ? Icons.stop : Icons.sensors),
        label: Text(switch (daSala) {
          null => 'Iniciar leitura',
          EstadoConferencia(lendo: true) => 'Parar',
          EstadoConferencia(lendo: false) => 'Continuar',
        }),
      ),
      body: _ComPreview(
        mostrar: ref.watch(fonteDeItensProvider) == FonteDeItens.camera,
        preview: ref.watch(previewDaCameraProvider),
        child: daSala == null
            ? Center(
                child: Text(
                  '${sala.esperados.length} itens esperados.\n'
                  'Toque em "Iniciar leitura".',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  LinearProgressIndicator(value: daSala.resultado.progresso),
                  const SizedBox(height: 8),
                  Text(
                    daSala.resultado.completa
                        ? 'Todos os itens esperados foram lidos.'
                        : '${(daSala.resultado.progresso * 100).round()}% dos itens lidos',
                    style: tema.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Numero(
                        'Encontrados',
                        '${daSala.resultado.encontrados.length}/${sala.esperados.length}',
                      ),
                      _Numero(
                        'Faltando',
                        '${daSala.resultado.faltando.length}',
                      ),
                      _Numero(
                        'Sobrando',
                        '${daSala.resultado.sobrando.length}',
                      ),
                      _Numero(
                        'Leituras (repetidas)',
                        '${daSala.totalDeLeituras} (${daSala.leiturasRepetidas})',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _ListaDeCodigos(
                    titulo: 'Faltando',
                    codigos: daSala.resultado.faltando,
                  ),
                  _ListaDeCodigos(
                    titulo: 'Sobrando (de outra sala)',
                    codigos: daSala.resultado.sobrando,
                  ),
                ],
              ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero(this.titulo, this.valor);

  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: tema.textTheme.labelMedium),
            Text(valor, style: tema.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _ListaDeCodigos extends StatelessWidget {
  const _ListaDeCodigos({required this.titulo, required this.codigos});

  final String titulo;
  final Set<String> codigos;

  @override
  Widget build(BuildContext context) {
    if (codigos.isEmpty) return const SizedBox.shrink();
    final ordenados = codigos.toList()..sort();
    return ExpansionTile(
      title: Text('$titulo (${codigos.length})'),
      children: [
        for (final codigo in ordenados)
          ListTile(
            dense: true,
            title: Text(
              codigo,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
      ],
    );
  }
}

/// Mostra o preview da câmera em cima do conteúdo quando a fonte é a câmera.
class _ComPreview extends StatelessWidget {
  const _ComPreview({
    required this.mostrar,
    required this.preview,
    required this.child,
  });

  final bool mostrar;
  final Widget preview;
  final Widget child;

  @override
  Widget build(BuildContext context) => !mostrar
      ? child
      : Column(
          children: [
            SizedBox(height: 200, width: double.infinity, child: preview),
            Expanded(child: child),
          ],
        );
}
