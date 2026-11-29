// Contrato da ponte Flutter <-> Kotlin. O Pigeon lê este arquivo e gera o
// código Dart e Kotlin. Para gerar de novo, rode na raiz do monorepo:
//   dart run melos run pigeon
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/plataforma_api.g.dart',
    dartPackageName: 'inventario_rfid_native',
    kotlinOut:
        'android/src/main/kotlin/com/inventariorfid/inventario_rfid_native/PlataformaApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.inventariorfid.inventario_rfid_native',
    ),
  ),
)
/// Estado do NFC no aparelho.
enum EstadoNfcMsg { indisponivel, desligado, ligado }

/// Métodos que o Dart chama no Kotlin. Cada fase adiciona métodos aqui.
@HostApi()
abstract class PlataformaHostApi {
  EstadoNfcMsg estadoNfc();
}
