import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';
import '../conferencia/conferencia_page.dart';
import '../conferencias_salvas/apresentacao.dart';
import '../conferencias_salvas/conferencias_salvas_page.dart';
import '../nfc/gravar_tag_page.dart';
import '../nfc/identificar_sala_page.dart';
import '../qrcode/identificar_sala_por_qr_page.dart';

/// Tela inicial: escolhe a fonte das leituras dos itens, identifica a sala
/// (tag NFC ou QR Code), lista as salas para conferir e mostra o estado do NFC.
///
/// Fase 4: oferece "retomar" uma conferência em andamento que ficou salva
/// (o app fechou no meio) e abre a lista das conferências salvas.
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

    // A conferência em andamento mais recente vem do mesmo stream da lista
    // das salvas: o cartão some sozinho quando ela é concluída ou descartada.
    final salvas = ref.watch(conferenciasSalvasProvider).value ?? const [];
    final emAndamento = salvas
        .map((s) => s.conferencia)
        .where((c) => c.estado == EstadoDaConferencia.emAndamento)
        .firstOrNull;
    final naFila = salvas
        .where((s) => s.envio?.estado != null)
        .where((s) => s.envio!.estado != EstadoDoEnvio.enviado)
        .length;

    Future<void> retomar(RegistroDeConferencia conferencia) async {
      final sala = await ref
          .read(conferenciaProvider.notifier)
          .retomar(conferencia);
      if (context.mounted) abrirConferencia(sala);
    }

    Future<void> descartar(RegistroDeConferencia conferencia) async {
      final confirmou = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Descartar a conferência?'),
          content: Text(
            'As leituras da ${conferencia.nomeDaSala} serão apagadas do '
            'aparelho.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Descartar'),
            ),
          ],
        ),
      );
      if (confirmou == true) {
        await ref.read(conferenciaProvider.notifier).descartar(conferencia.id);
      }
    }

    // Só consulta o DataWedge quando o operador escolhe essa fonte.
    final dataWedge = fonte == FonteDeItens.dataWedge
        ? ref.watch(dataWedgeDisponivelProvider)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(ref.watch(ambienteProvider).nomeDoApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (emAndamento != null) ...[
            _CartaoDeRetomada(
              conferencia: emAndamento,
              aoRetomar: () => retomar(emAndamento),
              aoDescartar: () => descartar(emAndamento),
            ),
            const SizedBox(height: 16),
          ],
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
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => abrir(const ConferenciasSalvasPage()),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(
              naFila == 0
                  ? 'Conferências salvas'
                  : 'Conferências salvas ($naFila na fila)',
            ),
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

/// Oferece retomar a conferência que ficou em andamento.
class _CartaoDeRetomada extends StatelessWidget {
  const _CartaoDeRetomada({
    required this.conferencia,
    required this.aoRetomar,
    required this.aoDescartar,
  });

  final RegistroDeConferencia conferencia;
  final VoidCallback aoRetomar;
  final VoidCallback aoDescartar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final r = conferencia.resultado;
    return Card(
      color: tema.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Conferência em andamento', style: tema.textTheme.titleMedium),
            Text(
              '${conferencia.nomeDaSala} · iniciada em '
              '${formatarDataHora(conferencia.inicio)} · '
              '${r.encontrados.length}/${conferencia.esperados.length} '
              'encontrados',
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: aoDescartar,
                  child: const Text('Descartar'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: aoRetomar,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Retomar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
