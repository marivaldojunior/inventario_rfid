import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/features/inicio/inicio_page.dart';
import 'src/features/sincronizacao/sincronizacao_notifier.dart';
import 'src/providers.dart';

void main() {
  runApp(const ProviderScope(child: App()));
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ambiente = ref.watch(ambienteProvider);
    // Mantém o worker de sincronização vivo desde a abertura do app. Um
    // `listen` (e não um `watch`): o estado do worker muda a cada envio, e o
    // MaterialApp inteiro não precisa ser reconstruído.
    ref.listen(sincronizacaoProvider, (_, _) {});
    return MaterialApp(
      title: ambiente.nomeDoApp,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.brown,
          brightness: Brightness.dark,
        ),
      ),
      builder: (context, child) => ambiente.mostrarFaixa
          ? Banner(
              message: 'DEV',
              location: BannerLocation.topEnd,
              color: Colors.deepOrange,
              child: child!,
            )
          : child!,
      home: const InicioPage(),
    );
  }
}
