import 'dart:math';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 30, 10);

  group('PoliticaDeReenvio', () {
    const politica = PoliticaDeReenvio(
      atrasoInicial: Duration(seconds: 5),
      atrasoMaximo: Duration(minutes: 1),
    );

    test('o teto dobra a cada falha até o máximo', () {
      expect(
        [for (var n = 1; n <= 6; n++) politica.teto(n).inSeconds],
        [5, 10, 20, 40, 60, 60],
      );
    });

    test('um número alto de falhas não estoura (laço, e não shift)', () {
      expect(politica.teto(10000), const Duration(minutes: 1));
    });

    test('o atraso fica entre 0 e o teto (full jitter) e varia', () {
      final random = Random(3);
      final atrasos = [
        for (var i = 0; i < 200; i++) politica.atraso(3, random),
      ];
      expect(atrasos.every((a) => a >= Duration.zero), isTrue);
      expect(atrasos.every((a) => a <= const Duration(seconds: 20)), isTrue);
      expect(atrasos.toSet().length, greaterThan(50));
    });
  });

  group('ItemDaFila', () {
    const politica = PoliticaDeReenvio(limiteDeTentativas: 3);
    final novo = ItemDaFila.novo(
      conferenciaId: 'c1',
      chaveDeIdempotencia: 'k1',
      agora: t0,
    );

    test('nasce pendente e pronto para enviar', () {
      expect(novo.estado, EstadoDoEnvio.pendente);
      expect(novo.tentativas, 0);
      expect(novo.prontoParaEnviar(t0), isTrue);
    });

    test('caminho feliz: pendente → enviando → enviado', () {
      final enviando = novo.iniciarEnvio();
      expect(enviando.estado, EstadoDoEnvio.enviando);
      expect(enviando.tentativas, 1);
      expect(enviando.prontoParaEnviar(t0), isFalse);

      final enviado = enviando.aceito();
      expect(enviado.estado, EstadoDoEnvio.enviado);
      expect(enviado.chaveDeIdempotencia, 'k1');
    });

    test('falha temporária volta para pendente com backoff', () {
      final item = novo.iniciarEnvio().falhaTemporaria(
        erro: 'HTTP 503',
        agora: t0,
        politica: politica,
        random: Random(1),
      );
      expect(item.estado, EstadoDoEnvio.pendente);
      expect(item.ultimoErro, 'HTTP 503');
      expect(item.proximaTentativaEm.isBefore(t0), isFalse);
      expect(
        item.proximaTentativaEm.isAfter(t0.add(politica.teto(1))),
        isFalse,
      );
      // Fora da janela do backoff, o item fica pronto.
      expect(item.prontoParaEnviar(t0.add(politica.teto(1))), isTrue);
    });

    test('no limite de tentativas, vai para falhou', () {
      // `iniciarEnvio` não olha o relógio: o teste não precisa esperar.
      var item = novo;
      for (var i = 0; i < 3; i++) {
        item = item.iniciarEnvio().falhaTemporaria(
          erro: 'sem rede',
          agora: t0,
          politica: politica,
          random: Random(i),
        );
      }
      expect(item.estado, EstadoDoEnvio.falhou);
      expect(item.tentativas, 3);
      expect(item.prontoParaEnviar(t0.add(const Duration(days: 1))), isFalse);
    });

    test('falha permanente vai direto para falhou', () {
      final item = novo.iniciarEnvio().falhaPermanente('HTTP 422');
      expect(item.estado, EstadoDoEnvio.falhou);
      expect(item.tentativas, 1);
    });

    test(
      'reenviarAgora tira de falhou, zera as tentativas e mantém a chave',
      () {
        final falhou = novo.iniciarEnvio().falhaPermanente('HTTP 422');
        final item = falhou.reenviarAgora(t0);
        expect(item.estado, EstadoDoEnvio.pendente);
        expect(item.tentativas, 0);
        expect(item.chaveDeIdempotencia, 'k1');
        expect(item.prontoParaEnviar(t0), isTrue);
      },
    );

    test('reenviarAgora não mexe em enviando nem em enviado', () {
      final enviando = novo.iniciarEnvio();
      expect(enviando.reenviarAgora(t0), same(enviando));
      final enviado = enviando.aceito();
      expect(enviado.reenviarAgora(t0), same(enviado));
    });

    test('envio interrompido volta para pendente, pronto agora', () {
      final item = novo.iniciarEnvio().envioInterrompido(t0);
      expect(item.estado, EstadoDoEnvio.pendente);
      expect(item.tentativas, 1);
      expect(item.prontoParaEnviar(t0), isTrue);
    });

    test('uma transição fora de ordem é um erro de programação', () {
      expect(novo.aceito, throwsStateError);
      expect(() => novo.iniciarEnvio().iniciarEnvio(), throwsStateError);
    });
  });
}
