import 'dart:developer';

import 'package:inventario_rfid_core/inventario_rfid_core.dart';
import 'package:inventario_rfid_native/inventario_rfid_native.dart';

/// O coletor Zebra (DataWedge) como mais um [LeitorDeTags]: RFID UHF em massa
/// e código de barras pelo gatilho físico.
///
/// Divisão do trabalho (ADR 0003):
///
/// - O **Kotlin** recebe as Intents e agrupa por uma janela de 150 ms. Ele não
///   interpreta nada.
/// - **Este adaptador** só converte os tipos do Pigeon para o `_core`. É o
///   único lugar do app que conhece a `LoteDataWedgeMsg`.
/// - O **`_core`** separa os EPCs, normaliza (`interpretarLoteDataWedge`) e
///   remove os duplicados (`SessaoDeConferencia`).
///
/// O gatilho físico do coletor funciona mesmo sem "Iniciar leitura". Por
/// isso o adaptador descarta os lotes enquanto a conferência está parada: o
/// operador espera que "Parar" pare a contagem.
final class LeitorDeTagsDataWedge implements LeitorDeTags {
  LeitorDeTagsDataWedge({PlataformaNativa? plataforma})
    : _plataforma = plataforma ?? PlataformaNativa();

  final PlataformaNativa _plataforma;
  var _lendo = false;

  @override
  Stream<List<LeituraDeTag>> get lotes => _plataforma.lotesDataWedge
      .where((_) => _lendo)
      .map((lote) => interpretarLoteDataWedge(lote.leituras.map(_paraCore)))
      // Um lote só com origens ignoradas (cartão magnético, por exemplo)
      // não deve reconstruir a tela.
      .where((leituras) => leituras.isNotEmpty);

  /// Na primeira vez, o Kotlin também cria o perfil do DataWedge.
  @override
  Future<void> iniciar() async {
    _lendo = true;
    await _plataforma.iniciarLeituraDataWedge();
  }

  @override
  Future<void> parar() async {
    _lendo = false;
    await _plataforma.pararLeituraDataWedge();
  }

  static IntentDataWedge _paraCore(LeituraDataWedgeMsg msg) => IntentDataWedge(
    dataHora: DateTime.fromMillisecondsSinceEpoch(msg.timestampMs),
    source: msg.source,
    labelType: msg.labelType,
    dataString: msg.dataString,
    decodeData: msg.decodeData,
  );
}

/// `true` quando o aparelho tem o DataWedge (é um coletor Zebra).
///
/// Um erro da ponte (por exemplo, o app fora do Android) vira `false`: a tela
/// mostra "sem DataWedge" e o app não quebra.
Future<bool> dataWedgeDisponivel({PlataformaNativa? plataforma}) async {
  try {
    return await (plataforma ?? PlataformaNativa()).dataWedgeDisponivel();
  } on Exception catch (e) {
    // `PlatformException` (canal sem resposta) ou `MissingPluginException`.
    log('DataWedge indisponível: $e', name: 'datawedge');
    return false;
  }
}
