import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:http/http.dart' as http;
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

/// Um registro que o painel não conseguiu ler.
final class RegistroIgnorado {
  const RegistroIgnorado({required this.posicao, required this.motivo});

  /// Posição do registro na lista recebida, a partir de 0.
  final int posicao;

  final ErroDeFormato motivo;

  @override
  String toString() => 'RegistroIgnorado($posicao, $motivo)';
}

/// O resultado de uma carga: as conferências lidas e as ignoradas.
final class CargaDeConferencias {
  const CargaDeConferencias({
    required this.conferencias,
    this.ignorados = const [],
  });

  final List<RegistroDeConferencia> conferencias;

  /// Os registros com um formato mais novo ou com um campo inválido.
  final List<RegistroIgnorado> ignorados;
}

/// De onde o painel lê as conferências.
///
/// Ainda não existe um backend (veja o ADR 0004). Por isso, a interface tem 2
/// implementações: [FonteDeExemplo] lê um arquivo JSON do próprio painel, e
/// [FonteHttp] lê de um servidor futuro. A tela não sabe qual delas usa.
abstract interface class FonteDeConferencias {
  /// Uma descrição curta para o rodapé, por exemplo "dados de exemplo".
  String get descricao;

  /// Lança uma exceção só quando a fonte inteira falha (rede, HTTP, texto que
  /// não é uma lista JSON). Um registro ruim não lança: ele vai para
  /// [CargaDeConferencias.ignorados].
  Future<CargaDeConferencias> carregar();
}

/// Lê uma lista JSON de conferências no formato do `_core`.
///
/// Decisão: a leitura é **tolerante por registro**. Um aparelho com uma
/// versão nova do app pode enviar o formato 2 antes de o painel ser
/// atualizado. Se um registro ruim derrubasse a lista inteira, o painel
/// ficaria vazio por causa de 1 aparelho. Assim, o painel mostra o que
/// consegue ler e conta o resto, com o motivo.
///
/// Lança [FormatException] quando o texto não é uma lista JSON.
CargaDeConferencias lerListaDeConferencias(String texto) {
  final Object? json;
  try {
    json = jsonDecode(texto);
  } on FormatException {
    throw const FormatException('A resposta não é um JSON válido.');
  }
  if (json is! List<Object?>) {
    throw const FormatException('A resposta não é uma lista de conferências.');
  }
  final conferencias = <RegistroDeConferencia>[];
  final ignorados = <RegistroIgnorado>[];
  for (final (posicao, item) in json.indexed) {
    if (item is! Map<String, Object?>) {
      ignorados.add(
        RegistroIgnorado(posicao: posicao, motivo: const CampoInvalido('json')),
      );
      continue;
    }
    // A mesma função que o app usa nos testes do envio: o painel e o app
    // leem o JSON com uma regra só (o `_core` compartilhado).
    switch (decodificarConferencia(item)) {
      case Sucesso(valor: final conferencia):
        conferencias.add(conferencia);
      case Falha(:final motivo):
        ignorados.add(RegistroIgnorado(posicao: posicao, motivo: motivo));
    }
  }
  return CargaDeConferencias(conferencias: conferencias, ignorados: ignorados);
}

/// Lê as conferências de um arquivo JSON empacotado com o painel.
final class FonteDeExemplo implements FonteDeConferencias {
  FonteDeExemplo(this._bundle, {this.caminho = caminhoPadrao});

  static const caminhoPadrao = 'assets/conferencias_exemplo.json';

  final AssetBundle _bundle;
  final String caminho;

  @override
  String get descricao => 'dados de exemplo';

  @override
  Future<CargaDeConferencias> carregar() async =>
      lerListaDeConferencias(await _bundle.loadString(caminho));
}

/// Lê as conferências de `GET <base>/conferencias`.
///
/// O servidor ainda não existe. O contrato esperado é uma lista JSON com
/// conferências no formato do `_core`, a mesma estrutura que o app envia no
/// `POST`. Armadilha do Flutter Web: o navegador só deixa o painel ler a
/// resposta se o servidor mandar o cabeçalho CORS
/// (`Access-Control-Allow-Origin`) com a origem do painel. Sem ele, o
/// `http` lança um `ClientException` sem detalhes, e o erro real só aparece
/// no console do navegador.
final class FonteHttp implements FonteDeConferencias {
  FonteHttp({required this.base, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  final Uri base;
  final http.Client _cliente;

  /// Sem um limite, uma rede ruim deixa o indicador de progresso para sempre.
  static const _limite = Duration(seconds: 15);

  @override
  String get descricao => base.host;

  @override
  Future<CargaDeConferencias> carregar() async {
    final uri = base.resolve('conferencias');
    final resposta = await _cliente
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(_limite);
    if (resposta.statusCode != 200) {
      throw http.ClientException(
        'O servidor respondeu ${resposta.statusCode}.',
        uri,
      );
    }
    // `body` decodifica pelo charset do cabeçalho e usa Latin-1 quando o
    // cabeçalho não tem charset. O JSON é sempre UTF-8 (RFC 8259), então a
    // decodificação usa os bytes.
    return lerListaDeConferencias(utf8.decode(resposta.bodyBytes));
  }
}
