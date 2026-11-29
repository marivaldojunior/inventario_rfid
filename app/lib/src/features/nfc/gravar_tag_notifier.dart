import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import '../../providers.dart';
import '../conferencia/conferencia_notifier.dart';

/// Estado da tela "Gravar tag da sala".
sealed class EstadoGravacao {
  const EstadoGravacao();
}

final class GravacaoOciosa extends EstadoGravacao {
  const GravacaoOciosa();
}

/// O pedido está no Kotlin, esperando o operador aproximar uma tag.
final class AguardandoTagParaGravar extends EstadoGravacao {
  const AguardandoTagParaGravar(this.sala);

  final Sala sala;
}

final class TagGravada extends EstadoGravacao {
  const TagGravada(this.sala, this.uid);

  final Sala sala;
  final List<int> uid;
}

final class GravacaoFalhou extends EstadoGravacao {
  const GravacaoFalhou(this.sala, this.falha);

  final Sala sala;
  final FalhaGravacao falha;
}

/// `autoDispose`: sair da tela cancela o pedido pendente. Sem isso, a próxima
/// tag aproximada em outra tela seria gravada sem o operador saber.
final gravarTagProvider =
    NotifierProvider.autoDispose<GravarTagNotifier, EstadoGravacao>(
      GravarTagNotifier.new,
    );

class GravarTagNotifier extends Notifier<EstadoGravacao> {
  late LeitorNfc _leitor;
  var _pendente = false;

  @override
  EstadoGravacao build() {
    _leitor = ref.watch(leitorNfcProvider);
    ref.onDispose(() {
      if (_pendente) _leitor.cancelarGravacao();
    });
    return const GravacaoOciosa();
  }

  Future<void> gravar(Sala sala) async {
    // O código vem da lista de salas do app, não do operador: um código
    // inválido é um erro de programação (há um teste para a lista).
    final conteudo = switch (TagDaSala.criar(sala.codigo)) {
      Sucesso(:final valor) => valor.conteudo,
      Falha() => throw ArgumentError.value(sala.codigo, 'sala.codigo'),
    };
    state = AguardandoTagParaGravar(sala);
    _pendente = true;
    final resultado = await _leitor.gravarTexto(conteudo);
    _pendente = false;
    // A tela pode ter saído enquanto a gravação esperava a tag.
    if (!ref.mounted) return;
    state = switch (resultado) {
      Sucesso(:final valor) => TagGravada(sala, valor),
      // Cancelar é escolha do operador: volta ao início, sem mensagem de erro.
      Falha(motivo: FalhaGravacao.cancelada) => const GravacaoOciosa(),
      Falha(:final motivo) => GravacaoFalhou(sala, motivo),
    };
  }

  Future<void> cancelar() => _leitor.cancelarGravacao();
}
