import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';
import '../conferencia/conferencia_page.dart';
import '../nfc/gravar_tag_page.dart';
import '../nfc/identificar_sala_page.dart';
import '../qrcode/identificar_sala_por_qr_page.dart';

/// Tela inicial: escolhe a fonte das leituras dos itens, identifica a sala
/// (tag NFC ou QR Code), lista as salas para conferir e mostra o estado do NFC.
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final nfc = ref.watch(estadoNfcProvider);
    final salas = ref.watch(salasProvider);
    final fonte = ref.watch(fonteDeItensProvider);
    void abrir(Widget pagina) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => pagina));

    /// Abre uma tela que usa a câmera só depois de garantir a permissão. Sem a
    /// permissão, o CameraX falha ao vincular e o preview fica preto.
    Future<void> abrirComCamera(Widget pagina) async {
      final permitida = await ref.read(permissaoDaCameraProvider).garantir();
      if (!context.mounted) return;
      if (permitida) {
        abrir(pagina);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Sem a permissão de câmera. Libere a câmera nas configurações.',
            ),
          ),
        );
      }
    }

    /// Fora de um coletor Zebra, a conferência pelo DataWedge não abre: o
    /// operador veria a tela parada, sem nenhuma leitura, e sem saber por quê.
    Future<void> abrirComDataWedge(Widget pagina) async {
      final disponivel = await ref.read(dataWedgeDisponivelProvider.future);
      if (!context.mounted) return;
      if (disponivel) {
        abrir(pagina);
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(_semDataWedge)));
      }
    }

    void abrirConferencia(Sala sala) => switch (fonte) {
      FonteDeItens.camera => abrirComCamera(ConferenciaPage(sala: sala)),
      FonteDeItens.dataWedge => abrirComDataWedge(ConferenciaPage(sala: sala)),
      FonteDeItens.simuladorRfid => abrir(ConferenciaPage(sala: sala)),
    };

    // Só consulta o DataWedge quando o operador escolhe essa fonte.
    final dataWedge = fonte == FonteDeItens.dataWedge
        ? ref.watch(dataWedgeDisponivelProvider)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(ref.watch(ambienteProvider).nomeDoApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () => abrir(const IdentificarSalaPage()),
            icon: const Icon(Icons.nfc),
            label: const Text('Identificar sala pela tag'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => abrirComCamera(const IdentificarSalaPorQrPage()),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Identificar sala por QR Code'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => abrir(const GravarTagPage()),
            icon: const Icon(Icons.edit_note),
            label: const Text('Gravar tag da sala'),
          ),
          const SizedBox(height: 24),
          Text('Leitura dos itens', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<FonteDeItens>(
            segments: const [
              // Rótulos curtos: os 3 segmentos cabem num celular de 360 dp.
              ButtonSegment(
                value: FonteDeItens.simuladorRfid,
                icon: Icon(Icons.sensors),
                label: Text('Simulador'),
              ),
              ButtonSegment(
                value: FonteDeItens.camera,
                icon: Icon(Icons.qr_code_scanner),
                label: Text('Câmera'),
              ),
              ButtonSegment(
                value: FonteDeItens.dataWedge,
                icon: Icon(Icons.barcode_reader),
                label: Text('Zebra'),
              ),
            ],
            selected: {fonte},
            onSelectionChanged: (escolha) => ref
                .read(fonteDeItensProvider.notifier)
                .escolher(escolha.single),
          ),
          if (dataWedge != null) ...[
            const SizedBox(height: 8),
            switch (dataWedge) {
              AsyncData(value: true) => const Text(
                'Coletor Zebra encontrado. Use "Iniciar leitura" para o RFID '
                'e o gatilho do coletor para os códigos de barras.',
              ),
              AsyncData() || AsyncError() => Text(
                _semDataWedge,
                style: TextStyle(color: tema.colorScheme.error),
              ),
              _ => const Text('Procurando o DataWedge…'),
            },
          ],
          const SizedBox(height: 24),
          Text('Salas para conferir', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final sala in salas)
            Card(
              child: ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: Text(sala.nome),
                subtitle: Text('${sala.esperados.length} itens esperados'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => abrirConferencia(sala),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'A sala vem da tag NFC, do QR Code ou da lista. Os itens vêm do '
            'simulador RFID, da câmera (códigos de barras e QR Codes das '
            'etiquetas) ou do coletor Zebra (RFID e scanner, pelo DataWedge).',
            style: tema.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.nfc),
              title: const Text('NFC'),
              subtitle: Text(switch (nfc) {
                AsyncData(:final value) => _descricao(value),
                AsyncError() => 'Erro ao consultar o NFC',
                _ => 'Consultando…',
              }),
              trailing: IconButton(
                tooltip: 'Consultar de novo',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(estadoNfcProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _semDataWedge =
      'Este aparelho não tem o DataWedge (não é um coletor Zebra). Use o '
      'simulador ou a câmera.';

  static String _descricao(EstadoNfc estado) => switch (estado) {
    EstadoNfc.indisponivel => 'Este aparelho não tem NFC',
    EstadoNfc.desligado => 'Desligado: ligue nas configurações do Android',
    EstadoNfc.ligado => 'Ligado',
  };
}
