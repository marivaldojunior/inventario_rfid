import 'package:go_router/go_router.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import 'formatos.dart';

/// O detalhe de uma conferência e as outras conferências da mesma sala.
class DetalheDaConferencia extends StatelessWidget {
  const DetalheDaConferencia({
    required this.conferencia,
    required this.todas,
    super.key,
  });

  final RegistroDeConferencia conferencia;

  /// Todas as conferências carregadas, para o histórico da sala.
  final List<RegistroDeConferencia> todas;

  @override
  Widget build(BuildContext context) {
    final c = conferencia;
    final resultado = c.resultado;
    final tema = Theme.of(context);
    final daMesmaSala =
        todas
            .where((o) => o.codigoDaSala == c.codigoDaSala && o.id != c.id)
            .toList()
          ..sort((a, b) => b.inicio.compareTo(a.inicio));
    return ListView(
      key: const Key('detalhe'),
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Sala ${c.codigoDaSala} · ${c.nomeDaSala}',
          style: tema.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        SelectableText('Conferência ${c.id}', style: tema.textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 24,
          runSpacing: 4,
          children: [
            Text('Início: ${formatarDataHora(c.inicio)}'),
            Text('Fim: ${c.fim == null ? '—' : formatarDataHora(c.fim!)}'),
            Text('Estado: ${nomeDoEstado(c.estado)}'),
            Text('Operador: ${c.operador ?? 'não informado'}'),
            Text('Leituras: ${c.totalDeLeituras}'),
          ],
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: resultado.progresso),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _Indicador(titulo: 'Encontrados', itens: resultado.encontrados),
            _Indicador(titulo: 'Faltando', itens: resultado.faltando),
            _Indicador(titulo: 'Sobrando', itens: resultado.sobrando),
          ],
        ),
        const SizedBox(height: 24),
        Text('Leituras', style: tema.textTheme.titleMedium),
        const SizedBox(height: 8),
        // Rolagem horizontal: no celular, a tabela fica mais larga que a tela
        // e rola de lado, em vez de cortar as colunas.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Código')),
              DataColumn(label: Text('Origem')),
              DataColumn(label: Text('Primeira leitura')),
              DataColumn(label: Text('Vezes'), numeric: true),
              DataColumn(label: Text('RSSI (dBm)'), numeric: true),
            ],
            rows: [
              for (final l in c.leituras)
                DataRow(
                  cells: [
                    DataCell(Text(l.codigo)),
                    DataCell(Text(nomeDaOrigem(l.origem))),
                    DataCell(Text(formatarDataHora(l.primeiraLeitura))),
                    DataCell(Text('${l.vezes}')),
                    DataCell(Text(l.rssi?.toString() ?? '—')),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Outras conferências da sala ${c.codigoDaSala}',
          style: tema.textTheme.titleMedium,
        ),
        if (daMesmaSala.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Nenhuma outra conferência desta sala.'),
          )
        else
          for (final o in daMesmaSala)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(formatarDataHora(o.inicio)),
              subtitle: Text(
                '${nomeDoEstado(o.estado)} · '
                '${o.resultado.encontrados.length}/${o.esperados.length}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/conferencias/${o.id}'),
            ),
      ],
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({required this.titulo, required this.itens});

  final String titulo;
  final Set<String> itens;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ordenados = itens.toList()..sort();
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: tema.textTheme.labelLarge),
              Text('${itens.length}', style: tema.textTheme.displaySmall),
              for (final item in ordenados) Text(item),
            ],
          ),
        ),
      ),
    );
  }
}
