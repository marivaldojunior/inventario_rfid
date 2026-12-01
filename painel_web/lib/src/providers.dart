import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'dados/fonte_de_conferencias.dart';
import 'dominio/filtro_de_conferencias.dart';

/// URL base do servidor, por `--dart-define=URL_DO_SERVIDOR=https://...`.
///
/// Vazia por padrão: sem backend, o painel usa os dados de exemplo. No
/// Flutter Web, o `--dart-define` entra no JavaScript gerado. Então ele serve
/// para uma URL, mas nunca para um segredo: qualquer pessoa lê o valor no
/// navegador.
const urlDoServidor = String.fromEnvironment('URL_DO_SERVIDOR');

final fonteProvider = Provider<FonteDeConferencias>((ref) {
  if (urlDoServidor.isEmpty) return FonteDeExemplo(rootBundle);
  // A barra no fim faz o `resolve('conferencias')` somar o caminho em vez de
  // trocar o último segmento da URL base.
  final base = urlDoServidor.endsWith('/') ? urlDoServidor : '$urlDoServidor/';
  return FonteHttp(base: Uri.parse(base));
});

/// A carga das conferências. "Atualizar" chama `ref.invalidate` neste
/// provider.
final cargaProvider = FutureProvider<CargaDeConferencias>(
  (ref) => ref.watch(fonteProvider).carregar(),
  // O Riverpod 3 tenta de novo sozinho quando um provider falha. Aqui a
  // falha mostra a mensagem e o botão "Tentar de novo": a pessoa decide, e
  // o painel não fica repetindo pedidos a um servidor fora do ar.
  retry: (_, _) => null,
);

/// O estado dos filtros da lista.
///
/// O filtro fica num `Notifier`, e não no `State` da tela: no layout de 2
/// painéis, a lista é construída de novo a cada troca de rota, e um estado
/// local perderia os filtros a cada clique.
final class FiltroNotifier extends Notifier<FiltroDeConferencias> {
  @override
  FiltroDeConferencias build() => const FiltroDeConferencias();

  void mudar(FiltroDeConferencias novo) => state = novo;

  void limpar() => state = const FiltroDeConferencias();
}

final filtroProvider = NotifierProvider<FiltroNotifier, FiltroDeConferencias>(
  FiltroNotifier.new,
);

/// A lista filtrada. Vazia enquanto a carga não termina.
final conferenciasFiltradasProvider = Provider<List<RegistroDeConferencia>>((
  ref,
) {
  final carga = ref.watch(cargaProvider).value;
  if (carga == null) return const [];
  return ref.watch(filtroProvider).aplicar(carga.conferencias);
});
