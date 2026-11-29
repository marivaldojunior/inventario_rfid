package com.inventariorfid.inventario_rfid_native

import android.content.Context
import android.view.View
import androidx.camera.view.PreviewView
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Cria o preview nativo da câmera para o `AndroidView` do Flutter. */
internal class CameraPreviewFactory(
    private val camera: CameraController,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        CameraPreviewPlatformView(context, camera)

    companion object {
        /** Precisa ser igual ao `viewType` usado no Dart (`CameraPreviewNativa`). */
        const val VIEW_TYPE = "inventario_rfid_native/camera_preview"
    }
}

/**
 * A câmera liga quando o widget entra na árvore e desliga no `dispose`. O
 * número do vínculo evita que o `dispose` atrasado de um preview antigo
 * desligue a câmera de um preview novo (veja `CameraController.desvincular`).
 */
internal class CameraPreviewPlatformView(
    context: Context,
    private val camera: CameraController,
) : PlatformView {

    private val previewView = PreviewView(context).apply {
        // COMPATIBLE usa TextureView: funciona nos 2 modos de composição do
        // AndroidView (o modo TLHC não desenha SurfaceView).
        implementationMode = PreviewView.ImplementationMode.COMPATIBLE
        scaleType = PreviewView.ScaleType.FILL_CENTER
    }

    private val vinculo = camera.vincular(previewView)

    override fun getView(): View = previewView

    override fun dispose() = camera.desvincular(vinculo)
}
