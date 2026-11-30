import 'package:inventario_rfid_core/inventario_rfid_core.dart';

/// A situação de uma conferência, pelos números do `_core`.
enum Situacao {
  /// Nenhum item faltando e nenhum item sobrando.
  semDivergencia,

  /// Pelo menos 1 item faltando ou sobrando.
  comDivergencia,
}

/// A situação da conferência, calculada pelo `resultado` do `_core`.
///
/// O painel não lê o bloco `resumo` do JSON: ele recalcula os números com a
/// mesma regra do app (`conferir`). Assim, o painel e o app nunca mostram
/// números diferentes para a mesma conferência.
Situacao situacaoDe(RegistroDeConferencia c) {
  final r = c.resultado;
  return r.faltando.isEmpty && r.sobrando.isEmpty
      ? Situacao.semDivergencia
      : Situacao.comDivergencia;
}

/// Os filtros da lista de conferências. `null` significa "todos".
///
/// Fica em Dart puro, fora dos widgets, para os testes não precisarem de uma
/// tela. Fica no painel, e não no `_core`, porque só o painel filtra assim.
final class FiltroDeConferencias {
  const FiltroDeConferencias({
    this.busca = '',
    this.estado,
    this.situacao,
    this.codigoDaSala,
    this.desde,
    this.ate,
  });

  /// Texto livre: procura no código e no nome da sala e no id.
  final String busca;

  final EstadoDaConferencia? estado;
  final Situacao? situacao;
  final String? codigoDaSala;

  /// Primeiro dia do período, no fuso do navegador. Só a data conta.
  final DateTime? desde;

  /// Último dia do período, incluído, no fuso do navegador.
  final DateTime? ate;

  bool get vazio =>
      busca.trim().isEmpty &&
      estado == null &&
      situacao == null &&
      codigoDaSala == null &&
      desde == null &&
      ate == null;

  // Um `copyWith` com funções: o padrão `campo ?? this.campo` não deixa
  // voltar um filtro para `null` ("todos").
  FiltroDeConferencias copiar({
    String? busca,
    EstadoDaConferencia? Function()? estado,
    Situacao? Function()? situacao,
    String? Function()? codigoDaSala,
    DateTime? Function()? desde,
    DateTime? Function()? ate,
  }) => FiltroDeConferencias(
    busca: busca ?? this.busca,
    estado: estado == null ? this.estado : estado(),
    situacao: situacao == null ? this.situacao : situacao(),
    codigoDaSala: codigoDaSala == null ? this.codigoDaSala : codigoDaSala(),
    desde: desde == null ? this.desde : desde(),
    ate: ate == null ? this.ate : ate(),
  );

  bool aceita(RegistroDeConferencia c) {
    if (estado != null && c.estado != estado) return false;
    if (situacao != null && situacaoDe(c) != situacao) return false;
    if (codigoDaSala != null && c.codigoDaSala != codigoDaSala) return false;
    // O JSON traz as datas em UTC. O período que a pessoa escolhe é no fuso
    // dela: a conferência das 22h de 10/03 em Brasília é 01h de 11/03 em
    // UTC. Por isso a comparação usa a data local do início.
    final dia = _soData(c.inicio.toLocal());
    if (desde != null && dia.isBefore(_soData(desde!))) return false;
    if (ate != null && dia.isAfter(_soData(ate!))) return false;
    final termo = normalizarBusca(busca);
    if (termo.isEmpty) return true;
    return normalizarBusca('${c.codigoDaSala} ${c.nomeDaSala} ${c.id}')
        .contains(termo);
  }

  /// As conferências aceitas, da mais recente para a mais antiga.
  List<RegistroDeConferencia> aplicar(Iterable<RegistroDeConferencia> todas) =>
      todas.where(aceita).toList()
        ..sort((a, b) => b.inicio.compareTo(a.inicio));
}

DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);

const _semAcento = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'ê': 'e', 'è': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', //
};

/// Minúsculas e sem acento: "Almoxarifado" acha "almoxarifádo".
String normalizarBusca(String texto) {
  final minusculas = texto.trim().toLowerCase();
  final saida = StringBuffer();
  for (final letra in minusculas.split('')) {
    saida.write(_semAcento[letra] ?? letra);
  }
  return saida.toString();
}

/// Os códigos das salas, sem repetição e em ordem, para o filtro por sala.
///
/// Uma sala pode aparecer com nomes diferentes em conferências diferentes (o
/// registro guarda o nome do momento). O filtro usa o código; o nome mostrado
/// é o da conferência mais recente.
Map<String, String> salasDe(Iterable<RegistroDeConferencia> conferencias) {
  final ordenadas = conferencias.toList()
    ..sort((a, b) => a.inicio.compareTo(b.inicio));
  final nomes = <String, String>{
    for (final c in ordenadas) c.codigoDaSala: c.nomeDaSala,
  };
  final codigos = nomes.keys.toList()..sort();
  return {for (final codigo in codigos) codigo: nomes[codigo]!};
}
