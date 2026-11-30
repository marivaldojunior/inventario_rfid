import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/fonte_de_conferencias.dart';
import '../dominio/filtro_de_conferencias.dart';
import '../providers.dart';
import 'formatos.dart';

/// A barra de filtros e a lista de conferências.
class ListaDeConferencias extends ConsumerWidget {
  const ListaDeConferencias({
    required this.carga,
    required this.idSelecionado,
    super.key,
  });

  final CargaDeConferencias carga;
  final String? idSelecionado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtradas = ref.watch(conferenciasFiltradasProvider);
    final tema = Theme.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: BarraDeFiltros(carga: carga)),
        if (carga.ignorados.isNotEmpty)
          SliverToBoxAdapter(child: _AvisoDeIgnorados(carga.ignorados)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Text(
              '${filtradas.length} de ${carga.conferencias.length} '
              'conferências',
              style: tema.textTheme.labelLarge,
            ),
          ),
        ),
        if (filtradas.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Nenhuma conferência com estes filtros.'),
              ),
            ),
          )
        else
          // Lista preguiçosa: o painel pode receber milhares de conferências,
          // e só os itens visíveis são construídos.
          SliverList.builder(
            itemCount: filtradas.length,
            itemBuilder: (context, i) => _ItemDaLista(
              conferencia: filtradas[i],
              selecionado: filtradas[i].id == idSelecionado,
            ),
          ),
      ],
    );
  }
}

class _ItemDaLista extends StatelessWidget {
  const _ItemDaLista({required this.conferencia, required this.selecionado});

  final RegistroDeConferencia conferencia;
  final bool selecionado;

  @override
  Widget build(BuildContext context) {
    final c = conferencia;
    final resultado = c.resultado;
    final divergente = situacaoDe(c) == Situacao.comDivergencia;
    final cores = Theme.of(context).colorScheme;
    return ListTile(
      selected: selecionado,
      selectedTileColor: cores.secondaryContainer,
      title: Text('Sala ${c.codigoDaSala} · ${c.nomeDaSala}'),
      subtitle: Text(
        '${formatarDataHora(c.inicio)} · ${nomeDoEstado(c.estado)} · '
        '${resultado.encontrados.length}/${c.esperados.length}',
      ),
      trailing: divergente
          ? Tooltip(
              message:
                  'Faltando ${resultado.faltando.length}, '
                  'sobrando ${resultado.sobrando.length}',
              child: Icon(Icons.warning_amber, color: cores.error),
            )
          : Icon(Icons.check_circle_outline, color: cores.primary),
      // `go` troca a URL. A URL é o estado da seleção: o link
      // `#/conferencias/<id>` abre o painel já nesta conferência.
      onTap: () => context.go('/conferencias/${c.id}'),
    );
  }
}

class _AvisoDeIgnorados extends StatelessWidget {
  const _AvisoDeIgnorados(this.ignorados);

  final List<RegistroIgnorado> ignorados;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: cores.errorContainer,
      child: ExpansionTile(
        leading: Icon(Icons.info_outline, color: cores.onErrorContainer),
        title: Text(
          '${ignorados.length} registro(s) ignorado(s)',
          style: TextStyle(color: cores.onErrorContainer),
        ),
        children: [
          for (final i in ignorados)
            ListTile(
              dense: true,
              title: Text('Posição ${i.posicao}: ${descreverErro(i.motivo)}'),
            ),
        ],
      ),
    );
  }
}

/// O campo de busca guarda o próprio `TextEditingController`.
///
/// Armadilha: um controller criado dentro do `build` volta a cada letra
/// digitada (o filtro muda, a barra reconstrói), e o cursor pula para o
/// início. O controller vive no `State`, e o `ref.listen` só copia o filtro
/// para o campo quando a mudança vem de fora, por exemplo de "Limpar".
class _CampoDeBusca extends ConsumerStatefulWidget {
  const _CampoDeBusca();

  @override
  ConsumerState<_CampoDeBusca> createState() => _CampoDeBuscaState();
}

class _CampoDeBuscaState extends ConsumerState<_CampoDeBusca> {
  late final _controller = TextEditingController(
    text: ref.read(filtroProvider).busca,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(filtroProvider, (_, novo) {
      if (novo.busca != _controller.text) _controller.text = novo.busca;
    });
    return TextField(
      controller: _controller,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        labelText: 'Buscar sala ou id',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (texto) {
        final notifier = ref.read(filtroProvider.notifier);
        notifier.mudar(ref.read(filtroProvider).copiar(busca: texto));
      },
    );
  }
}

/// Busca, estado, situação, sala e período.
class BarraDeFiltros extends ConsumerWidget {
  const BarraDeFiltros({required this.carga, super.key});

  final CargaDeConferencias carga;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroProvider);
    final notifier = ref.read(filtroProvider.notifier);
    final salas = salasDe(carga.conferencias);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CampoDeBusca(),
          const SizedBox(height: 12),
          // Wrap: os filtros ficam numa linha no desktop e quebram em várias
          // linhas no celular, sem um layout para cada tamanho.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final e in EstadoDaConferencia.values)
                FilterChip(
                  label: Text(nomeDoEstado(e)),
                  selected: filtro.estado == e,
                  onSelected: (sim) => notifier.mudar(
                    filtro.copiar(estado: () => sim ? e : null),
                  ),
                ),
              for (final s in Situacao.values)
                FilterChip(
                  label: Text(nomeDaSituacao(s)),
                  selected: filtro.situacao == s,
                  onSelected: (sim) => notifier.mudar(
                    filtro.copiar(situacao: () => sim ? s : null),
                  ),
                ),
              // Largura máxima e reticências: o nome de uma sala pode ser
              // longo, e no celular o menu transbordaria a linha do Wrap.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: DropdownButton<String?>(
                  isExpanded: true,
                  value: filtro.codigoDaSala,
                  hint: const Text('Todas as salas'),
                  items: [
                    const DropdownMenuItem(child: Text('Todas as salas')),
                    for (final MapEntry(key: codigo, value: nome)
                        in salas.entries)
                      DropdownMenuItem(
                        value: codigo,
                        child: Text(
                          '$codigo · $nome',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (codigo) =>
                      notifier.mudar(filtro.copiar(codigoDaSala: () => codigo)),
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text(
                  filtro.desde == null
                      ? 'Período'
                      : '${formatarData(filtro.desde!)} a '
                            '${formatarData(filtro.ate!)}',
                ),
                onPressed: () => _escolherPeriodo(context, ref),
              ),
              if (!filtro.vazio)
                TextButton(
                  onPressed: notifier.limpar,
                  child: const Text('Limpar filtros'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _escolherPeriodo(BuildContext context, WidgetRef ref) async {
    final filtro = ref.read(filtroProvider);
    final agora = DateTime.now();
    final periodo = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(agora.year + 1),
      initialDateRange: filtro.desde == null
          ? null
          : DateTimeRange(start: filtro.desde!, end: filtro.ate!),
    );
    if (periodo == null) return;
    ref
        .read(filtroProvider.notifier)
        .mudar(
          ref
              .read(filtroProvider)
              .copiar(desde: () => periodo.start, ate: () => periodo.end),
        );
  }
}
