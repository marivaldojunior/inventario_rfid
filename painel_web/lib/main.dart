import 'package:material_ui/material_ui.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

void main() => runApp(const PainelApp());

class PainelApp extends StatelessWidget {
  const PainelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Painel de inventário',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      home: const PainelPage(),
    );
  }
}

/// Fase 0: mostra uma conferência de exemplo calculada pelo mesmo `_core` do
/// app mobile. A Fase 5 troca o exemplo pelos dados sincronizados.
class PainelPage extends StatelessWidget {
  const PainelPage({super.key});

  static final exemplo = conferir(
    esperados: {'EPC-001', 'EPC-002', 'EPC-003', 'EPC-004'},
    lidos: ['EPC-001', 'EPC-003', 'EPC-004', 'EPC-999'],
  );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Painel de inventário')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Sala 101 · exemplo', style: tema.textTheme.titleLarge),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: exemplo.progresso),
          const SizedBox(height: 16),
          // Wrap: os cartões ficam lado a lado no desktop e empilhados no celular.
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _Indicador(titulo: 'Encontrados', itens: exemplo.encontrados),
              _Indicador(titulo: 'Faltando', itens: exemplo.faltando),
              _Indicador(titulo: 'Sobrando', itens: exemplo.sobrando),
            ],
          ),
        ],
      ),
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
    return SizedBox(
      width: 240,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: tema.textTheme.labelLarge),
              Text('${itens.length}', style: tema.textTheme.displaySmall),
              for (final item in itens) Text(item),
            ],
          ),
        ),
      ),
    );
  }
}
