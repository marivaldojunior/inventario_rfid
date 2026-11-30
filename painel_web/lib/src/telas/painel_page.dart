import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/fonte_de_conferencias.dart';
import '../providers.dart';
import 'detalhe_da_conferencia.dart';
import 'lista_de_conferencias.dart';

/// Largura a partir da qual a lista e o detalhe ficam lado a lado.
///
/// É o início da classe "expanded" das window size classes do Material 3
/// (m3.material.io/foundations/layout/applying-layout/window-size-classes).
/// Abaixo dela (celular e tablet em retrato), a lista e o detalhe ocupam a
/// tela inteira, um de cada vez.
const larguraDeDoisPaineis = 840.0;

/// A página única do painel: lista, detalhe ou os 2 lado a lado.
///
/// Decisão: a lista e o detalhe são **a mesma página** com 2 layouts, e não
/// 2 rotas com telas diferentes. A rota só diz qual conferência está
/// selecionada ([idSelecionado]). Assim, quando a pessoa aumenta a janela do
/// navegador, a tela passa de 1 para 2 painéis sem perder a seleção, e o
/// mesmo link funciona no celular e no desktop.
class PainelPage extends ConsumerWidget {
  const PainelPage({this.idSelecionado, super.key});

  final String? idSelecionado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carga = ref.watch(cargaProvider);
    final fonte = ref.watch(fonteProvider);
    return LayoutBuilder(
      builder: (context, restricoes) {
        final doisPaineis = restricoes.maxWidth >= larguraDeDoisPaineis;
        final soDetalhe = !doisPaineis && idSelecionado != null;
        return Scaffold(
          appBar: AppBar(
            // No layout de 1 painel, o detalhe tem a seta de voltar. A seta
            // usa `go('/')`, e não `pop`: quem abriu o link direto no detalhe
            // não tem uma página anterior na pilha.
            leading: soDetalhe
                ? IconButton(
                    tooltip: 'Voltar para a lista',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go('/'),
                  )
                : null,
            title: const Text('Painel de inventário'),
            actions: [
              IconButton(
                tooltip: 'Atualizar',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(cargaProvider),
              ),
            ],
          ),
          body: switch (carga) {
            AsyncData(:final value) => _Conteudo(
              carga: value,
              idSelecionado: idSelecionado,
              doisPaineis: doisPaineis,
            ),
            AsyncError(:final error) => _Erro(erro: error),
            _ => const Center(child: CircularProgressIndicator()),
          },
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              'Fonte: ${fonte.descricao}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        );
      },
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({
    required this.carga,
    required this.idSelecionado,
    required this.doisPaineis,
  });

  final CargaDeConferencias carga;
  final String? idSelecionado;
  final bool doisPaineis;

  @override
  Widget build(BuildContext context) {
    final lista = ListaDeConferencias(
      carga: carga,
      idSelecionado: idSelecionado,
    );
    if (doisPaineis) {
      return Row(
        children: [
          // Largura fixa para a lista: no monitor largo, o espaço extra vai
          // para o detalhe, que tem a tabela das leituras.
          SizedBox(width: 440, child: lista),
          const VerticalDivider(width: 1),
          Expanded(child: _detalheOuAviso(context)),
        ],
      );
    }
    return idSelecionado == null ? lista : _detalheOuAviso(context);
  }

  Widget _detalheOuAviso(BuildContext context) {
    final id = idSelecionado;
    if (id == null) {
      return const Center(child: Text('Selecione uma conferência na lista.'));
    }
    final RegistroDeConferencia? conferencia = carga.conferencias
        .where((c) => c.id == id)
        .firstOrNull;
    if (conferencia == null) {
      // Um link antigo ou com um id errado. O painel avisa e não quebra.
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('A conferência $id não foi encontrada.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Ver todas as conferências'),
            ),
          ],
        ),
      );
    }
    return DetalheDaConferencia(
      key: ValueKey(id),
      conferencia: conferencia,
      todas: carga.conferencias,
    );
  }
}

class _Erro extends ConsumerWidget {
  const _Erro({required this.erro});

  final Object erro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Não foi possível carregar as conferências.'),
            const SizedBox(height: 8),
            Text('$erro', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.invalidate(cargaProvider),
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}
