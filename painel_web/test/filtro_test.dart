import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_web/src/dominio/filtro_de_conferencias.dart';

RegistroDeConferencia _conferencia({
  required String id,
  String sala = '101',
  String nome = 'Almoxarifado',
  required DateTime inicio,
  bool concluida = true,
  Set<String> esperados = const {'A', 'B'},
  List<String> lidos = const ['A', 'B'],
}) => RegistroDeConferencia(
  id: id,
  codigoDaSala: sala,
  nomeDaSala: nome,
  inicio: inicio,
  fim: concluida ? inicio.add(const Duration(minutes: 10)) : null,
  esperados: esperados,
  leituras: [
    for (final codigo in lidos)
      LeituraRegistrada(
        codigo: codigo,
        origem: OrigemDaTag.rfid,
        primeiraLeitura: inicio,
      ),
  ],
);

void main() {
  // Datas locais: o filtro por período usa o fuso de quem roda o teste, e o
  // teste passa em qualquer fuso.
  final completa = _conferencia(id: '1', inicio: DateTime(2026, 11, 10, 9));
  final comFalta = _conferencia(
    id: '2',
    inicio: DateTime(2026, 11, 20, 9),
    lidos: ['A'],
  );
  final andamento = _conferencia(
    id: '3',
    sala: '102',
    nome: 'Sala de reuniões',
    inicio: DateTime(2026, 11, 29, 9),
    concluida: false,
  );
  final todas = [completa, comFalta, andamento];

  List<String> ids(FiltroDeConferencias f) =>
      f.aplicar(todas).map((c) => c.id).toList();

  test('sem filtro, devolve todas da mais recente para a mais antiga', () {
    expect(ids(const FiltroDeConferencias()), ['3', '2', '1']);
    expect(const FiltroDeConferencias().vazio, isTrue);
  });

  test('filtra pelo estado e pela situação', () {
    expect(
      ids(const FiltroDeConferencias(estado: EstadoDaConferencia.emAndamento)),
      ['3'],
    );
    expect(ids(const FiltroDeConferencias(situacao: Situacao.comDivergencia)), [
      '2',
    ]);
    expect(situacaoDe(completa), Situacao.semDivergencia);
  });

  test('uma leitura de outra sala também é divergência', () {
    final sobrando = _conferencia(
      id: '4',
      inicio: DateTime(2026, 11, 1),
      lidos: ['A', 'B', 'X'],
    );
    expect(situacaoDe(sobrando), Situacao.comDivergencia);
  });

  test('filtra pela sala e pelo período, com o último dia incluído', () {
    expect(ids(const FiltroDeConferencias(codigoDaSala: '101')), ['2', '1']);
    expect(
      ids(
        FiltroDeConferencias(
          desde: DateTime(2026, 11, 10),
          ate: DateTime(2026, 11, 20),
        ),
      ),
      ['2', '1'],
    );
  });

  test('o período usa a data local, e não a data em UTC', () {
    // 23h30 locais: em UTC pode ser o dia seguinte (ou o mesmo dia, no
    // fuso UTC). O filtro do dia 15 aceita a conferência nos 2 casos.
    final tarde = _conferencia(
      id: '5',
      inicio: DateTime(2026, 11, 15, 23, 30).toUtc(),
    );
    final filtro = FiltroDeConferencias(
      desde: DateTime(2026, 11, 15),
      ate: DateTime(2026, 11, 15),
    );
    expect(filtro.aceita(tarde), isTrue);
  });

  test('a busca ignora maiúsculas e acentos', () {
    expect(ids(const FiltroDeConferencias(busca: 'REUNIOES')), ['3']);
    expect(ids(const FiltroDeConferencias(busca: '  almoxarifádo ')), [
      '2',
      '1',
    ]);
    expect(normalizarBusca('Ação'), 'acao');
  });

  test('copiar volta um filtro para "todos"', () {
    const filtro = FiltroDeConferencias(codigoDaSala: '101', busca: 'x');
    final semSala = filtro.copiar(codigoDaSala: () => null);
    expect(semSala.codigoDaSala, isNull);
    expect(semSala.busca, 'x');
  });

  test('salasDe usa o nome da conferência mais recente', () {
    final antiga = _conferencia(
      id: '6',
      nome: 'Almox',
      inicio: DateTime(2026, 1, 1),
    );
    expect(salasDe([completa, antiga, andamento]), {
      '101': 'Almoxarifado',
      '102': 'Sala de reuniões',
    });
  });
}
