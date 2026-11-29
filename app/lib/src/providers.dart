import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventario_rfid_core/inventario_rfid_core.dart';

import 'ambiente.dart';
import 'infra/leitor_nfc_nativo.dart';

/// Ambiente do build (flavor). Nos testes, troque com `overrideWithValue`.
final ambienteProvider = Provider<Ambiente>((ref) => Ambiente.atual);

/// Leitor de NFC. Nos testes, use o `LeitorNfcFake`.
final leitorNfcProvider = Provider<LeitorNfc>((ref) => LeitorNfcNativo());

/// Estado atual do NFC.
final estadoNfcProvider = FutureProvider<EstadoNfc>(
  (ref) => ref.watch(leitorNfcProvider).estado(),
);
