package com.inventariorfid.inventario_rfid_native

import android.content.Context
import androidx.camera.core.CameraSelector
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/**
 * Ponto de entrada do plugin.
 *
 * - [PlataformaHostApi] (Pigeon): métodos que o Dart chama.
 * - [TagsNfcStreamHandler] (Pigeon, EventChannel): tags lidas para o Dart.
 * - [CodigosStreamHandler] e [CameraPreviewFactory]: códigos lidos pela câmera.
 * - [LotesDataWedgeStreamHandler] e [ControladorDataWedge]: leitura em massa
 *   pelo DataWedge dos coletores Zebra (RFID e código de barras), em lotes.
 * - [ActivityAware]: o Reader Mode do NFC precisa da Activity em primeiro
 *   plano. O plugin repassa a Activity para o [ControladorNfc] e para o
 *   [ControladorDataWedge] (que segue o `onStart`/`onStop` dela).
 *
 * O plugin só traduz chamadas. A lógica do NFC fica no [ControladorNfc], e o
 * significado dos dados (qual sala é a tag) fica no Dart.
 */
class InventarioRfidNativePlugin : FlutterPlugin, ActivityAware, PlataformaHostApi {

    private val emissor = EmissorDeTags()
    private val emissorDeCodigos = EmissorDeCodigos()
    private val emissorDataWedge = EmissorDeLotesDataWedge()
    private val permissao = PermissaoCameraHandler()
    private lateinit var contexto: Context
    private lateinit var nfc: ControladorNfc
    private lateinit var analisador: AnalisadorDeCodigos
    private lateinit var camera: CameraController
    private lateinit var dataWedge: ControladorDataWedge
    private var activityBinding: ActivityPluginBinding? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        contexto = binding.applicationContext
        nfc = ControladorNfc(contexto, emissor::emitir)
        dataWedge = ControladorDataWedge(contexto, emissorDataWedge::emitir)
        emissorDataWedge.aoMudarOuvinte = dataWedge::aoMudarOuvinte
        analisador = AnalisadorDeCodigos(emissorDeCodigos::emitir)
        camera = CameraController(
            contexto,
            analisador,
            CameraSelector.DEFAULT_BACK_CAMERA,
            aoFalhar = { _, _ -> },
        )
        PlataformaHostApi.setUp(binding.binaryMessenger, this)
        TagsNfcStreamHandler.register(binding.binaryMessenger, emissor)
        CodigosStreamHandler.register(binding.binaryMessenger, emissorDeCodigos)
        LotesDataWedgeStreamHandler.register(binding.binaryMessenger, emissorDataWedge)
        binding.platformViewRegistry.registerViewFactory(
            CameraPreviewFactory.VIEW_TYPE,
            CameraPreviewFactory(camera),
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PlataformaHostApi.setUp(binding.binaryMessenger, null)
        nfc.desanexar(cancelarPendente = true)
        camera.liberar()
        analisador.fechar()
        dataWedge.liberar()
    }

    // ---- ActivityAware ---------------------------------------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        nfc.anexar(binding.activity)
        dataWedge.anexar(binding.activity)
        anexarCamera(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        nfc.desanexar(cancelarPendente = false)
        dataWedge.desanexar()
        desanexarCamera()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        nfc.anexar(binding.activity)
        dataWedge.anexar(binding.activity)
        anexarCamera(binding)
    }

    override fun onDetachedFromActivity() {
        nfc.desanexar(cancelarPendente = true)
        dataWedge.desanexar()
        desanexarCamera()
    }

    private fun anexarCamera(binding: ActivityPluginBinding) {
        activityBinding = binding
        permissao.activity = binding.activity
        binding.addRequestPermissionsResultListener(permissao)
        camera.lifecycleOwner = binding.activity as? LifecycleOwner
    }

    private fun desanexarCamera() {
        activityBinding?.removeRequestPermissionsResultListener(permissao)
        activityBinding = null
        permissao.activity = null
        camera.lifecycleOwner = null
    }

    // ---- PlataformaHostApi -----------------------------------------------------------

    override fun estadoNfc(): EstadoNfcMsg = nfc.estado()

    override fun iniciarLeituraNfc() = nfc.iniciarLeitura()

    override fun pararLeituraNfc() = nfc.pararLeitura()

    override fun gravarNaProximaTag(payloadTexto: ByteArray, callback: (Result<ResultadoGravacaoMsg>) -> Unit) =
        nfc.gravarNaProximaTag(payloadTexto, callback)

    override fun cancelarGravacao() = nfc.cancelarGravacao()

    override fun statusPermissaoCamera(): StatusPermissaoMsg = permissao.status(contexto)

    override fun solicitarPermissaoCamera(callback: (Result<StatusPermissaoMsg>) -> Unit) =
        permissao.solicitar(callback)

    override fun pausarCamera() {
        analisador.pausado = true
    }

    override fun retomarCamera() {
        analisador.pausado = false
    }

    override fun dataWedgeDisponivel(): Boolean = dataWedge.disponivel()

    override fun iniciarLeituraDataWedge() = dataWedge.iniciarLeitura()

    override fun pararLeituraDataWedge() = dataWedge.pararLeitura()
}

/**
 * Guarda o sink do EventChannel dos lotes do DataWedge e avisa o
 * [ControladorDataWedge] quando o Dart começa ou para de escutar. Sem ouvinte,
 * o receiver nem fica registrado.
 */
internal class EmissorDeLotesDataWedge : LotesDataWedgeStreamHandler() {
    private var sink: PigeonEventSink<LoteDataWedgeMsg>? = null
    var aoMudarOuvinte: (Boolean) -> Unit = {}

    override fun onListen(p0: Any?, sink: PigeonEventSink<LoteDataWedgeMsg>) {
        this.sink = sink
        aoMudarOuvinte(true)
    }

    override fun onCancel(p0: Any?) {
        sink = null
        aoMudarOuvinte(false)
    }

    fun emitir(lote: LoteDataWedgeMsg) {
        sink?.success(lote)
    }
}

/** Guarda o sink do EventChannel dos códigos enquanto o Dart escuta. */
internal class EmissorDeCodigos : CodigosStreamHandler() {
    private var sink: PigeonEventSink<LeituraDeCodigoMsg>? = null

    override fun onListen(p0: Any?, sink: PigeonEventSink<LeituraDeCodigoMsg>) {
        this.sink = sink
    }

    override fun onCancel(p0: Any?) {
        sink = null
    }

    fun emitir(leitura: LeituraDeCodigoMsg) {
        sink?.success(leitura)
    }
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
