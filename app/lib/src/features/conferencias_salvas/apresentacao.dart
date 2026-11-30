import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:material_ui/material_ui.dart';

/// Textos e ícones comuns às telas das conferências salvas.
///
/// Sem o pacote `intl`: o app só mostra datas num formato fixo, e o pacote
/// traria os dados de todos os idiomas para 2 linhas de código.
String formatarDataHora(DateTime data) {
  final d = data.toLocal();
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)}/${d.year} '
      '${dois(d.hour)}:${dois(d.minute)}';
}

String nomeDaOrigem(OrigemDaTag origem) => switch (origem) {
  OrigemDaTag.rfid => 'RFID',
  OrigemDaTag.codigoDeBarras => 'Código de barras',
  OrigemDaTag.nfc => 'NFC',
};

IconData iconeDaOrigem(OrigemDaTag origem) => switch (origem) {
  OrigemDaTag.rfid => Icons.sensors,
  OrigemDaTag.codigoDeBarras => Icons.qr_code_2,
  OrigemDaTag.nfc => Icons.nfc,
};

/// O texto curto do estado do envio. `null` = conferência em andamento.
String textoDoEnvio(ItemDaFila? envio) => switch (envio) {
  null => 'Em andamento',
  ItemDaFila(estado: EstadoDoEnvio.pendente, tentativas: 0) => 'Na fila',
  ItemDaFila(estado: EstadoDoEnvio.pendente) => 'Nova tentativa em breve',
  ItemDaFila(estado: EstadoDoEnvio.enviando) => 'Enviando',
  ItemDaFila(estado: EstadoDoEnvio.enviado) => 'Enviada',
  ItemDaFila(estado: EstadoDoEnvio.falhou) => 'Falhou',
};

/// Uma etiqueta com o ícone e o texto do estado do envio.
class EtiquetaDoEnvio extends StatelessWidget {
  const EtiquetaDoEnvio(this.envio, {super.key});

  final ItemDaFila? envio;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (icone, cor) = switch (envio?.estado) {
      null => (Icons.edit_note, cores.secondary),
      EstadoDoEnvio.pendente => (Icons.schedule, cores.tertiary),
      EstadoDoEnvio.enviando => (Icons.cloud_upload_outlined, cores.primary),
      EstadoDoEnvio.enviado => (Icons.cloud_done_outlined, cores.primary),
      EstadoDoEnvio.falhou => (Icons.error_outline, cores.error),
    };
    return Chip(
      avatar: Icon(icone, color: cor, size: 18),
      label: Text(textoDoEnvio(envio)),
      visualDensity: VisualDensity.compact,
    );
  }
}
