import '../resultado.dart';
import 'leitor_nfc.dart';
import 'texto_ndef.dart';

/// Conteúdo da tag NFC na porta de uma sala: um registro NDEF Text com o
/// texto `sala:<código>`, por exemplo `sala:101`.
///
/// Decisões do formato:
///
/// - **Prefixo `sala:`.** Uma tag NFC pode ter qualquer texto (um cartão de
///   visita, uma URL, a tag de outro sistema). O prefixo separa "tag de outro
///   sistema" de "tag de sala com código errado", e deixa espaço para outros
///   tipos no futuro (por exemplo `item:`).
/// - **Só o código, não o nome.** O nome da sala muda; o código fica. O app
///   procura a sala pelo código na lista local.
/// - **Código curto, de 1 a 16 caracteres (letras, dígitos, `-` e `_`).** Uma
///   NTAG213 tem 144 bytes livres. `sala:` + 16 caracteres + 3 bytes de
///   cabeçalho Text cabem com folga, e o código fica fácil de digitar.
/// - **Texto, não URI.** Um registro URI abre o navegador em qualquer
///   celular. O texto só tem significado para este app.
final class TagDaSala {
  const TagDaSala._(this.codigo);

  static const prefixo = 'sala:';

  static final _codigoValido = RegExp(r'^[A-Za-z0-9_-]{1,16}$');

  /// Valida o [codigo] para gravar numa tag.
  static Resultado<TagDaSala, FalhaTagDaSala> criar(String codigo) =>
      _codigoValido.hasMatch(codigo)
      ? Sucesso(TagDaSala._(codigo))
      : const Falha(FalhaTagDaSala.codigoInvalido);

  /// Lê o texto de uma tag.
  ///
  /// Aceita espaços nas pontas e o prefixo em maiúsculas (`SALA:101`): são
  /// erros comuns de quem grava a tag com outro app. O código fica como está.
  static Resultado<TagDaSala, FalhaTagDaSala> ler(String texto) {
    final limpo = texto.trim();
    if (limpo.isEmpty) return const Falha(FalhaTagDaSala.semTexto);
    if (!limpo.toLowerCase().startsWith(prefixo)) {
      return const Falha(FalhaTagDaSala.outroFormato);
    }
    return criar(limpo.substring(prefixo.length).trim());
  }

  final String codigo;

  /// Texto para gravar no registro NDEF.
  String get conteudo => '$prefixo$codigo';

  @override
  bool operator ==(Object other) =>
      other is TagDaSala && other.codigo == codigo;

  @override
  int get hashCode => codigo.hashCode;

  @override
  String toString() => 'TagDaSala($conteudo)';
}

/// Por que a tag lida não identifica uma sala.
enum FalhaTagDaSala {
  /// A tag não tem registro NDEF de texto (tag nova ou vazia).
  semTexto,

  /// O registro de texto existe, mas os bytes estão corrompidos.
  textoIlegivel,

  /// O texto não começa com `sala:` (tag de outro sistema).
  outroFormato,

  /// O texto começa com `sala:`, mas o código é vazio, longo ou tem
  /// caracteres inválidos.
  codigoInvalido,
}

/// Junta as 2 etapas da leitura: decodificar o registro NDEF Text e ler o
/// formato `sala:<código>`.
Resultado<TagDaSala, FalhaTagDaSala> identificarSala(TagNfcLida tag) {
  final payload = tag.payloadTexto;
  if (payload == null) return const Falha(FalhaTagDaSala.semTexto);
  return switch (decodificarTextoNdef(payload)) {
    Sucesso(:final valor) => TagDaSala.ler(valor.texto),
    Falha(motivo: FalhaTextoNdef.vazio) => const Falha(FalhaTagDaSala.semTexto),
    Falha() => const Falha(FalhaTagDaSala.textoIlegivel),
  };
}
