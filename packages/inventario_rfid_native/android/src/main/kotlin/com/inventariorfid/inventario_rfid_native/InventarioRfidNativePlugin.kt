package com.inventariorfid.inventario_rfid_native

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/**
 * Ponto de entrada do plugin.
 *
 * - [PlataformaHostApi] (Pigeon): métodos que o Dart chama.
 * - [TagsNfcStreamHandler] (Pigeon, EventChannel): tags lidas para o Dart.
 * - [ActivityAware]: o Reader Mode do NFC precisa da Activity em primeiro
 *   plano. O plugin repassa a Activity para o [ControladorNfc].
 *
 * O plugin só traduz chamadas. A lógica do NFC fica no [ControladorNfc], e o
 * significado dos dados (qual sala é a tag) fica no Dart.
 */
class InventarioRfidNativePlugin : FlutterPlugin, ActivityAware, PlataformaHostApi {

    private val emissor = EmissorDeTags()
    private lateinit var nfc: ControladorNfc

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        nfc = ControladorNfc(binding.applicationContext, emissor::emitir)
        PlataformaHostApi.setUp(binding.binaryMessenger, this)
        TagsNfcStreamHandler.register(binding.binaryMessenger, emissor)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PlataformaHostApi.setUp(binding.binaryMessenger, null)
        nfc.desanexar(cancelarPendente = true)
    }

    // ---- ActivityAware ---------------------------------------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = nfc.anexar(binding.activity)

    override fun onDetachedFromActivityForConfigChanges() = nfc.desanexar(cancelarPendente = false)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        nfc.anexar(binding.activity)

    override fun onDetachedFromActivity() = nfc.desanexar(cancelarPendente = true)

    // ---- PlataformaHostApi -----------------------------------------------------------

    override fun estadoNfc(): EstadoNfcMsg = nfc.estado()

    override fun iniciarLeituraNfc() = nfc.iniciarLeitura()

    override fun pararLeituraNfc() = nfc.pararLeitura()

    override fun gravarNaProximaTag(payloadTexto: ByteArray, callback: (Result<ResultadoGravacaoMsg>) -> Unit) =
        nfc.gravarNaProximaTag(payloadTexto, callback)

    override fun cancelarGravacao() = nfc.cancelarGravacao()
}

/** Guarda o sink do EventChannel enquanto o Dart escuta as tags. */
internal class EmissorDeTags : TagsNfcStreamHandler() {
    private var sink: PigeonEventSink<TagNfcMsg>? = null

    override fun onListen(p0: Any?, sink: PigeonEventSink<TagNfcMsg>) {
        this.sink = sink
    }

    override fun onCancel(p0: Any?) {
        sink = null
    }

    /** Precisa rodar na main thread. Sem ouvinte, a tag é descartada. */
    fun emitir(tag: TagNfcMsg) {
        sink?.success(tag)
    }
}
