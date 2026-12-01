import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'src/telas/painel_page.dart';

void main() => runApp(const ProviderScope(child: PainelApp()));

/// As rotas do painel.
///
/// - `/`: a lista.
/// - `/conferencias/:id`: a lista com a conferência selecionada.
///
/// O painel usa a estratégia de URL padrão do Flutter Web, com `#`
/// (`/#/conferencias/<id>`). Alternativa descartada por enquanto: a URL sem
/// `#` (`usePathUrlStrategy`). Ela fica mais bonita, mas o servidor precisa
/// devolver o `index.html` para qualquer caminho. O GitHub Pages não faz isso
/// sozinho, e o deploy é a Fase 6. Veja o ADR 0005.
GoRouter criarRotas({String localizacaoInicial = '/'}) => GoRouter(
  initialLocation: localizacaoInicial,
  routes: [
    GoRoute(
      path: '/',
      // Sem animação entre as rotas: a lista e o detalhe são a mesma página
      // (veja `PainelPage`). Com a animação padrão, a página inteira
      // deslizaria a cada clique na lista do layout de 2 painéis.
      pageBuilder: (context, state) =>
          const NoTransitionPage(child: PainelPage()),
    ),
    GoRoute(
      path: '/conferencias/:id',
      pageBuilder: (context, state) => NoTransitionPage(
        child: PainelPage(idSelecionado: state.pathParameters['id']),
      ),
    ),
  ],
  // Um caminho desconhecido mostra a lista, em vez da página de erro.
  errorPageBuilder: (context, state) =>
      const NoTransitionPage(child: PainelPage()),
);

/// A raiz do painel: o tema, o português e as rotas.
///
/// É um `StatefulWidget` só para guardar o `GoRouter` (veja o `State`).
class PainelApp extends StatefulWidget {
  const PainelApp({this.localizacaoInicial = '/', super.key});

  /// Para os testes abrirem o painel direto num link.
  final String localizacaoInicial;

  @override
  State<PainelApp> createState() => _PainelAppState();
}

class _PainelAppState extends State<PainelApp> {
  // O `GoRouter` fica no `State`: ele guarda a navegação e não pode ser
  // recriado a cada `build`.
  late final _rotas = criarRotas(localizacaoInicial: widget.localizacaoInicial);

  @override
  void dispose() {
    _rotas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Painel de inventário',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      // Português no seletor de período e nos textos do Material.
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _rotas,
    );
  }
}
