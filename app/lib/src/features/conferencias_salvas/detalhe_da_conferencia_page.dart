import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';
import '../conferencia/conferencia_page.dart';
import 'apresentacao.dart';

/// O detalhe de uma conferência salva: datas, números, leituras com a
/// origem e o estado do envio.
class DetalheDaConferenciaPage extends ConsumerWidget {
  const DetalheDaConferenciaPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salva = ref.watch(conferenciaSalvaProvider(id));
    return Scaffold(
      appBar: AppBar(title: const Text('Conferência')),
      body: switch (salva) {
        AsyncData(value: null) => const Center(
          child: Text('Conferência não encontrada.'),
        ),
        AsyncData(value: final salva?) => _Detalhe(salva),
        AsyncError(:final error) => Center(child: Text('Erro: $error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Detalhe extends ConsumerWidget {
  const _Detalhe(this.salva);

  final ConferenciaSalva salva;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final c = salva.conferencia;
    final r = c.resultado;
    final envio = salva.envio;

    Future<void> retomar() async {
      final navegador = Navigator.of(context);
      final sala = await ref.read(conferenciaProvider.notifier).retomar(c);
      navegador.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => ConferenciaPage(sala: sala)),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(c.nomeDaSala, style: tema.textTheme.titleLarge),
        Text('Sala ${c.codigoDaSala}', style: tema.textTheme.bodySmall),
        const SizedBox(height: 8),
        _Linha('Início', formatarDataHora(c.inicio)),
        _Linha(
          'Fim',
          c.fim == null ? 'Em andamento' : formatarDataHora(c.fim!),
        ),
        _Linha(
          'Operador',
          c.operador ?? 'Não informado (o app ainda não tem login)',
        ),
        _Linha(
          'Leituras',
          '${c.totalDeLeituras} (${c.totalDeLeituras - c.leituras.length} repetidas)',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Numero(
              'Encontrados',
              '${r.encontrados.length}/${c.esperados.length}',
            ),
            _Numero('Faltando', '${r.faltando.length}'),
            _Numero('Sobrando', '${r.sobrando.length}'),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Envio', style: tema.textTheme.titleMedium),
                    const Spacer(),
                    EtiquetaDoEnvio(envio),
                  ],
                ),
                if (envio == null)
                  const Text(
                    'A conferência entra na fila de envio quando o operador '
                    'toca em "Concluir".',
                  )
                else ...[
                  _Linha('Tentativas', '${envio.tentativas}'),
                  if (envio.estado == EstadoDoEnvio.pendente &&
                      envio.tentativas > 0)
                    _Linha(
                      'Próxima tentativa',
                      formatarDataHora(envio.proximaTentativaEm),
                    ),
                  if (envio.ultimoErro case final erro?
                      when envio.estado != EstadoDoEnvio.enviado)
                    _Linha('Último erro', erro),
                  _Linha('Chave de idempotência', envio.chaveDeIdempotencia),
                ],
              ],
            ),
          ),
        ),
        if (c.estado == EstadoDaConferencia.emAndamento) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: retomar,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Retomar'),
          ),
        ],
        const SizedBox(height: 8),
        ExpansionTile(
          title: Text('Lidos (${c.leituras.length})'),
          children: [
            for (final l in c.leituras)
              ListTile(
                dense: true,
                leading: Icon(iconeDaOrigem(l.origem)),
                title: Text(
                  l.codigo,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                subtitle: Text(
                  '${nomeDaOrigem(l.origem)} · ${formatarDataHora(l.primeiraLeitura)}'
                  '${l.rssi == null ? '' : ' · ${l.rssi} dBm'}',
                ),
                trailing: Text('${l.vezes}x'),
              ),
          ],
        ),
        _Codigos('Faltando', r.faltando),
        _Codigos('Sobrando (de outra sala)', r.sobrando),
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$rotulo: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(text: valor),
        ],
      ),
    ),
  );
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

class _Codigos extends StatelessWidget {
  const _Codigos(this.titulo, this.codigos);

  final String titulo;
  final Set<String> codigos;

  @override
  Widget build(BuildContext context) {
    if (codigos.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      title: Text('$titulo (${codigos.length})'),
      children: [
        for (final codigo in codigos.toList()..sort())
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
