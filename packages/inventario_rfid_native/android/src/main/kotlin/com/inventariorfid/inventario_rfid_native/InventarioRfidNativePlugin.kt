package com.inventariorfid.inventario_rfid_native

import android.content.Context
import android.nfc.NfcAdapter
import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Ponto de entrada do plugin. Na Fase 0, a ponte só consulta o estado do NFC.
 * As próximas fases adicionam o Reader Mode e as Intents do DataWedge.
 */
class InventarioRfidNativePlugin : FlutterPlugin, PlataformaHostApi {

    private lateinit var contexto: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        contexto = binding.applicationContext
        PlataformaHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PlataformaHostApi.setUp(binding.binaryMessenger, null)
    }

    override fun estadoNfc(): EstadoNfcMsg {
        val adaptador = NfcAdapter.getDefaultAdapter(contexto) ?: return EstadoNfcMsg.INDISPONIVEL
        return if (adaptador.isEnabled) EstadoNfcMsg.LIGADO else EstadoNfcMsg.DESLIGADO
    }
}
