import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';

/// Estado da tela "Identificar sala".
sealed class EstadoIdentificacao {
  const EstadoIdentificacao();
}

/// Leitura ligada, nenhuma tag útil ainda.
final class AguardandoTagDaSala extends EstadoIdentificacao {
  const AguardandoTagDaSala();
}

/// A tag lida não tem o formato `sala:<código>`.
final class TagInvalida extends EstadoIdentificacao {
  const TagInvalida(this.tag, this.falha);

  final TagNfcLida tag;
  final FalhaTagDaSala falha;
}

/// A tag tem o formato certo, mas o código não está na lista de salas.
final class SalaDesconhecida extends EstadoIdentificacao {
  const SalaDesconhecida(this.tag, this.codigo);

  final TagNfcLida tag;
  final String codigo;
}

/// Sala encontrada. A tela navega para a conferência.
final class SalaIdentificada extends EstadoIdentificacao {
  const SalaIdentificada(this.sala);

  final Sala sala;
}

/// Decisão: `autoDispose`. A leitura NFC fica ligada só enquanto a tela está
/// aberta. Quando a tela sai, o Riverpod descarta o notifier, e o `onDispose`
/// desliga o Reader Mode. Assim o app não "segura" as tags nas outras telas.
final identificarSalaProvider =
    NotifierProvider.autoDispose<IdentificarSalaNotifier, EstadoIdentificacao>(
      IdentificarSalaNotifier.new,
    );

class IdentificarSalaNotifier extends Notifier<EstadoIdentificacao> {
  @override
  EstadoIdentificacao build() {
    final leitor = ref.watch(leitorNfcProvider);
    final salas = ref.watch(salasProvider);
    final assinatura = leitor.tags.listen((tag) => _aoLer(tag, leitor, salas));
    ref.onDispose(() {
      assinatura.cancel();
      leitor.pararLeitura();
    });
    leitor.iniciarLeitura();
    return const AguardandoTagDaSala();
  }

  void _aoLer(TagNfcLida tag, LeitorNfc leitor, List<Sala> salas) {
    // Depois de identificar, ignora outras tags (a tela já está navegando).
    if (state is SalaIdentificada) return;
    switch (identificarSala(tag)) {
      case Falha(:final motivo):
        state = TagInvalida(tag, motivo);
      case Sucesso(:final valor):
        final sala = salaPorCodigo(salas, valor.codigo);
        if (sala == null) {
          state = SalaDesconhecida(tag, valor.codigo);
        } else {
          leitor.pararLeitura();
          state = SalaIdentificada(sala);
        }
    }
  }
}
