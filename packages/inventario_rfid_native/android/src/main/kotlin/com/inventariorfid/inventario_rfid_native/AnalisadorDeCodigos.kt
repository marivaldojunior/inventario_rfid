package com.inventariorfid.inventario_rfid_native

import android.os.SystemClock
import androidx.camera.core.ExperimentalGetImage
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage

/**
 * Lê códigos de barras e QR Codes em cada frame e envia ao Dart só as
 * **aparições** de cada código (veja [DetectorDeAparicao]).
 *
 * Formatos escolhidos para auditoria e inventário: EAN-13, EAN-8, UPC-A e
 * UPC-E (produtos de varejo), Code 128 e Code 39 (etiquetas de logística e
 * patrimônio), ITF (caixas de embarque, o ITF-14) e os 2D QR Code e Data
 * Matrix. Restringir os formatos deixa o ML Kit mais rápido e reduz leituras
 * erradas de formatos que o fluxo não usa.
 */
@androidx.annotation.OptIn(markerClass = [ExperimentalGetImage::class])
internal class AnalisadorDeCodigos(
    private val emitir: (LeituraDeCodigoMsg) -> Unit,
) : ImageAnalysis.Analyzer {

    @Volatile var pausado: Boolean = false

    private val leitor = BarcodeScanning.getClient(
        BarcodeScannerOptions.Builder()
            .setBarcodeFormats(
                Barcode.FORMAT_EAN_13,
                Barcode.FORMAT_EAN_8,
                Barcode.FORMAT_UPC_A,
                Barcode.FORMAT_UPC_E,
                Barcode.FORMAT_CODE_128,
                Barcode.FORMAT_CODE_39,
                Barcode.FORMAT_ITF,
                Barcode.FORMAT_QR_CODE,
                Barcode.FORMAT_DATA_MATRIX,
            )
            .build(),
    )
    private val aparicoes = DetectorDeAparicao(ausenciaMinimaMs = 1_000)

    override fun analyze(imageProxy: ImageProxy) {
        val mediaImage = imageProxy.image
        if (pausado || mediaImage == null) {
            imageProxy.close()
            return
        }
        leitor.process(InputImage.fromMediaImage(mediaImage, imageProxy.imageInfo.rotationDegrees))
            .addOnSuccessListener { codigos ->
                if (pausado) return@addOnSuccessListener
                val agora = SystemClock.elapsedRealtime()
                for (codigo in codigos) {
                    val valor = codigo.rawValue ?: continue
                    if (aparicoes.apareceu(valor, agora)) {
                        emitir(
                            LeituraDeCodigoMsg(
                                valor = valor,
                                formato = formatoDe(codigo.format),
                                timestampMs = System.currentTimeMillis(),
                            ),
                        )
                    }
                }
            }
            .addOnCompleteListener { imageProxy.close() }
    }

    fun fechar() = leitor.close()

    private fun formatoDe(formato: Int) = when (formato) {
        Barcode.FORMAT_EAN_13 -> FormatoCodigoMsg.EAN13
        Barcode.FORMAT_EAN_8 -> FormatoCodigoMsg.EAN8
        Barcode.FORMAT_UPC_A -> FormatoCodigoMsg.UPC_A
        Barcode.FORMAT_UPC_E -> FormatoCodigoMsg.UPC_E
        Barcode.FORMAT_CODE_128 -> FormatoCodigoMsg.CODE128
        Barcode.FORMAT_CODE_39 -> FormatoCodigoMsg.CODE39
        Barcode.FORMAT_ITF -> FormatoCodigoMsg.ITF
        Barcode.FORMAT_QR_CODE -> FormatoCodigoMsg.QR_CODE
        Barcode.FORMAT_DATA_MATRIX -> FormatoCodigoMsg.DATA_MATRIX
        else -> FormatoCodigoMsg.OUTRO
    }
}

/**
 * Decide quando um código "apareceu": na primeira leitura, ou quando ele volta
 * depois de ficar fora da câmera por [ausenciaMinimaMs].
 *
 * Por que aparição, e não cada leitura: a câmera lê o mesmo código em quase
 * todos os frames (10 a 30 por segundo). Numa contagem, o operador passa um
 * item de cada vez na frente da câmera. Cada passagem é 1 unidade, e não 30.
 *
 * A diferença com o filtro do App 1 (`FiltroDeRepeticao`): aqui cada leitura
 * **renova** o tempo do código. Enquanto o item fica parado na frente da
 * câmera, nada é enviado; ele só conta de novo depois de sair e voltar.
 */
internal class DetectorDeAparicao(private val ausenciaMinimaMs: Long) {
    private val ultimaLeitura = HashMap<String, Long>()

    fun apareceu(valor: String, agoraMs: Long): Boolean {
        val anterior = ultimaLeitura.put(valor, agoraMs)
        // Limpa códigos antigos para o mapa não crescer sem fim.
        if (ultimaLeitura.size > 500) {
            ultimaLeitura.entries.removeAll { agoraMs - it.value > ausenciaMinimaMs }
        }
        return anterior == null || agoraMs - anterior > ausenciaMinimaMs
    }
}
