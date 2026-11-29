import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:test/test.dart';

void main() {
  group('SimuladorDeLeitor', () {
    test('lê todas as tags presentes, em lotes, com repetições', () async {
      final presentes = ['A', 'B', 'C', 'D', 'E'];
      final simulador = SimuladorDeLeitor(
        presentes: presentes,
        tamanhoDoLote: 3,
        semente: 42,
      );
      final lotes = <List<LeituraDeTag>>[];
      final assinatura = simulador.lotes.listen(lotes.add);

      for (var i = 0; i < 10; i++) {
        simulador.emitirLote();
      }
      await Future<void>.delayed(Duration.zero);

      final codigos = lotes.expand((l) => l).map((l) => l.codigo).toList();
      expect(codigos.toSet(), presentes.toSet());
      expect(codigos.length, greaterThan(presentes.length));
      expect(lotes.every((l) => l.length <= 3), isTrue);
      await assinatura.cancel();
      await simulador.fechar();
    });

    test('a mesma semente gera a mesma sequência', () async {
      Future<List<String>> sequencia() async {
        final s = SimuladorDeLeitor(presentes: ['A', 'B', 'C'], semente: 7);
        final codigos = <String>[];
        final assinatura = s.lotes.listen(
          (lote) => codigos.addAll(lote.map((l) => l.codigo)),
        );
        s
          ..emitirLote()
          ..emitirLote();
        await Future<void>.delayed(Duration.zero);
        await assinatura.cancel();
        await s.fechar();
        return codigos;
      }

      expect(await sequencia(), await sequencia());
    });

    test('sem tags no campo, não emite lote', () async {
      final simulador = SimuladorDeLeitor(presentes: []);
      var emitidos = 0;
      final assinatura = simulador.lotes.listen((_) => emitidos++);

      simulador.emitirLote();
      await Future<void>.delayed(Duration.zero);

      expect(emitidos, 0);
      await assinatura.cancel();
      await simulador.fechar();
    });
  });

  group('SessaoDeConferencia', () {
    LeituraDeTag tag(String codigo) => LeituraDeTag(
      codigo: codigo,
      origem: OrigemDaTag.rfid,
      dataHora: DateTime(2026, 11, 29),
    );

    test('conta códigos únicos e leituras repetidas', () {
      final sessao = SessaoDeConferencia(
        sala: '101',
        esperados: {'A', 'B', 'C'},
      );

      expect(sessao.registrar([tag('A'), tag('A'), tag('X')]), 2);
      expect(sessao.registrar([tag('A'), tag('B')]), 1);

      expect(sessao.totalDeLeituras, 5);
      expect(sessao.codigosUnicos, 3);
      expect(sessao.leiturasRepetidas, 2);
      expect(sessao.resultado.faltando, {'C'});
      expect(sessao.resultado.sobrando, {'X'});
    });
  });
}
