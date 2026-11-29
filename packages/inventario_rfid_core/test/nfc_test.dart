import 'dart:convert';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  group('texto NDEF', () {
    test('codifica em UTF-8 com o byte de status e o idioma', () {
      expect(codificarTextoNdef('sala:1'), [
        0x02, // UTF-8, idioma com 2 bytes.
        ...ascii.encode('pt'),
        ...ascii.encode('sala:1'),
      ]);
    });

    test('decodifica o que codifica (ida e volta)', () {
      for (final texto in ['sala:101', 'Almoxarifado — 2º andar', '📦', '']) {
        final payload = codificarTextoNdef(texto, idioma: 'pt-BR');

        expect(
          decodificarTextoNdef(payload),
          Sucesso<TextoNdef, FalhaTextoNdef>(
            TextoNdef(texto: texto, idioma: 'pt-BR'),
          ),
        );
      }
    });

    test('decodifica UTF-16 big-endian sem BOM (padrão do NFC Forum)', () {
      final payload = [0x82, ...ascii.encode('en'), 0x00, 0x41, 0x00, 0x42];

      expect(decodificarTextoNdef(payload).valorOuNull?.texto, 'AB');
    });

    test('decodifica UTF-16 little-endian com BOM', () {
      final payload = [0x80, 0xFF, 0xFE, 0x41, 0x00, 0x42, 0x00];

      expect(decodificarTextoNdef(payload).valorOuNull?.texto, 'AB');
    });

    test('ignora o bit reservado 6', () {
      final payload = [0x42, ...ascii.encode('pt'), ...ascii.encode('x')];

      expect(decodificarTextoNdef(payload).valorOuNull?.texto, 'x');
    });

    test('recusa payload vazio, cabeçalho e codificação inválidos', () {
      expect(decodificarTextoNdef([]), const Falha(FalhaTextoNdef.vazio));
      // Status diz 5 bytes de idioma, mas o payload só tem 2.
      expect(
        decodificarTextoNdef([0x05, 0x70, 0x74]),
        const Falha(FalhaTextoNdef.cabecalhoInvalido),
      );
      // Idioma com byte fora do ASCII.
      expect(
        decodificarTextoNdef([0x01, 0xC3]),
        const Falha(FalhaTextoNdef.cabecalhoInvalido),
      );
      // 0xC3 sozinho não é UTF-8 válido.
      expect(
        decodificarTextoNdef([0x00, 0xC3]),
        const Falha(FalhaTextoNdef.codificacaoInvalida),
      );
      // UTF-16 com número ímpar de bytes.
      expect(
        decodificarTextoNdef([0x80, 0x00, 0x41, 0x00]),
        const Falha(FalhaTextoNdef.codificacaoInvalida),
      );
    });

    test('idioma inválido é erro de programação', () {
      expect(
        () => codificarTextoNdef('x', idioma: 'português'),
        throwsArgumentError,
      );
      expect(
        () => codificarTextoNdef('x', idioma: 'a' * 64),
        throwsArgumentError,
      );
    });
  });

  group('TagDaSala', () {
    test('lê o formato sala:<código>', () {
      expect(TagDaSala.ler('sala:101').valorOuNull?.codigo, '101');
      expect(TagDaSala.ler('  SALA: A-12_b \n').valorOuNull?.codigo, 'A-12_b');
    });

    test('o conteúdo gravado volta como a mesma sala', () {
      final tag = TagDaSala.criar('205').valorOuNull!;

      expect(tag.conteudo, 'sala:205');
      expect(
        TagDaSala.ler(tag.conteudo),
        Sucesso<TagDaSala, FalhaTagDaSala>(tag),
      );
    });

    test('recusa texto vazio, outro formato e código inválido', () {
      expect(TagDaSala.ler('  '), const Falha(FalhaTagDaSala.semTexto));
      expect(
        TagDaSala.ler('https://exemplo.com'),
        const Falha(FalhaTagDaSala.outroFormato),
      );
      for (final codigo in ['', 'sala 1', '1/2', 'a' * 17, 'ç']) {
        expect(
          TagDaSala.ler('sala:$codigo'),
          const Falha(FalhaTagDaSala.codigoInvalido),
          reason: codigo,
        );
      }
    });

    test('identificarSala junta a decodificação NDEF e o formato', () {
      Resultado<TagDaSala, FalhaTagDaSala> identificar(List<int>? payload) =>
          identificarSala(
            TagNfcLida(
              uid: const [1],
              dataHora: DateTime(2026),
              payloadTexto: payload,
            ),
          );

      expect(
        identificar(codificarTextoNdef('sala:101')).valorOuNull?.codigo,
        '101',
      );
      expect(identificar(null), const Falha(FalhaTagDaSala.semTexto));
      expect(identificar([]), const Falha(FalhaTagDaSala.semTexto));
      expect(
        identificar([0x00, 0xC3]),
        const Falha(FalhaTagDaSala.textoIlegivel),
      );
      expect(
        identificar(codificarTextoNdef('olá')),
        const Falha(FalhaTagDaSala.outroFormato),
      );
    });
  });

  test('UID em hexadecimal com dois dígitos por byte', () {
    expect(uidEmHex([0x04, 0xA1, 0x0B]), '04:A1:0B');
  });

  group('LeitorNfcFake', () {
    late LeitorNfcFake leitor;

    setUp(() => leitor = LeitorNfcFake());
    tearDown(() => leitor.fechar());

    test('só entrega tags com a leitura ligada', () async {
      final lidas = <TagNfcLida>[];
      final assinatura = leitor.tags.listen(lidas.add);

      leitor.aproximar(LeitorNfcFake.tagComTexto('sala:1'));
      await leitor.iniciarLeitura();
      leitor.aproximar(LeitorNfcFake.tagComTexto('sala:2'));
      await leitor.pararLeitura();
      leitor.aproximar(LeitorNfcFake.tagComTexto('sala:3'));
      await Future<void>.delayed(Duration.zero);

      expect(lidas.map((t) => identificarSala(t).valorOuNull?.codigo), ['2']);
      await assinatura.cancel();
    });

    test('a gravação pendente vem antes da leitura', () async {
      final lidas = <TagNfcLida>[];
      final assinatura = leitor.tags.listen(lidas.add);
      await leitor.iniciarLeitura();

      final gravacao = leitor.gravarTexto('sala:101');
      expect(leitor.aguardandoTagParaGravar, isTrue);
      final tag = LeitorNfcFake.tagComTexto(null, uid: const [7, 8]);
      leitor.aproximar(tag);

      expect(await gravacao, Sucesso<List<int>, FalhaGravacao>(tag.uid));
      expect(leitor.textosGravados, ['sala:101']);
      await Future<void>.delayed(Duration.zero);
      expect(lidas, isEmpty);
      await assinatura.cancel();
    });

    test('devolve a falha configurada e não grava', () async {
      leitor.proximaFalhaDeGravacao = FalhaGravacao.somenteLeitura;

      final gravacao = leitor.gravarTexto('sala:101');
      leitor.aproximar(LeitorNfcFake.tagComTexto(null));

      expect(await gravacao, const Falha(FalhaGravacao.somenteLeitura));
      expect(leitor.textosGravados, isEmpty);
    });

    test('cancelar, ou pedir outra gravação, cancela a pendente', () async {
      final primeira = leitor.gravarTexto('sala:1');
      final segunda = leitor.gravarTexto('sala:2');
      expect(await primeira, const Falha(FalhaGravacao.cancelada));

      await leitor.cancelarGravacao();
      expect(await segunda, const Falha(FalhaGravacao.cancelada));
      expect(leitor.aguardandoTagParaGravar, isFalse);
    });

    test('NFC desligado falha na hora', () async {
      leitor.atual = EstadoNfc.desligado;

      expect(
        await leitor.gravarTexto('sala:1'),
        const Falha(FalhaGravacao.nfcDesligado),
      );
    });
  });
}
