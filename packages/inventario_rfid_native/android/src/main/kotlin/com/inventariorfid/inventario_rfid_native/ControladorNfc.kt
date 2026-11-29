package com.inventariorfid.inventario_rfid_native

import android.app.Activity
import android.content.Context
import android.nfc.FormatException
import android.nfc.NdefMessage
import android.nfc.NdefRecord
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.TagLostException
import android.nfc.tech.Ndef
import android.nfc.tech.NdefFormatable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import java.io.Closeable
import java.io.IOException
import java.util.concurrent.atomic.AtomicReference

/**
 * Leitura e gravação de tags NFC com o **Reader Mode**.
 *
 * ## Por que Reader Mode, e não foreground dispatch
 *
 * O foreground dispatch (`enableForegroundDispatch`) entrega a tag numa
 * `Intent`, em `onNewIntent` da Activity. O plugin precisaria de um
 * `NewIntentListener`, de um `PendingIntent` e de chamar enable/disable em cada
 * `onResume`/`onPause`. O Reader Mode é melhor para este app porque:
 *
 * 1. Entrega o objeto `Tag` direto num callback, sem `Intent`.
 * 2. Desliga a emulação de cartão (HCE) e o P2P enquanto está ligado: o
 *    celular só lê, e o leitor de catraca ou de pagamento não interfere.
 * 3. O próprio Android liga e desliga o modo nos `onResume`/`onPause` da
 *    Activity. O plugin chama `enableReaderMode` uma vez.
 * 4. O app não precisa de `intent-filter` de NFC no manifesto. Assim, a tag da
 *    sala não abre o app sozinha: o operador abre a tela "Identificar sala".
 *
 * O custo: o Reader Mode precisa de uma `Activity` (por isso o plugin é
 * `ActivityAware`), e só funciona com o app em primeiro plano.
 *
 * ## Threads
 *
 * - Os métodos públicos rodam na main thread (o Pigeon chama na main thread).
 * - [aoDescobrirTag] roda numa thread binder do sistema. A gravação faz
 *   entrada e saída bloqueante, e pode rodar ali sem travar a UI.
 * - O resultado volta para a main thread com o [principal], porque o
 *   `EventSink` e o callback do Pigeon só podem ser chamados nela.
 */
internal class ControladorNfc(
    private val contexto: Context,
    private val aoLerTag: (TagNfcMsg) -> Unit,
) {
    private class GravacaoPendente(
        val mensagem: NdefMessage,
        val callback: (Result<ResultadoGravacaoMsg>) -> Unit,
    )

    private val principal = Handler(Looper.getMainLooper())

    // Estes campos só mudam na main thread.
    private var activity: Activity? = null
    private var leituraLigada = false
    private var readerModeLigado = false

    // A thread binder e a main thread disputam a gravação pendente: a tag pode
    // chegar no mesmo instante em que o Dart cancela. O `getAndSet(null)`
    // garante que só uma das duas conclui a gravação (o callback do Pigeon só
    // pode ser chamado uma vez).
    private val gravacaoPendente = AtomicReference<GravacaoPendente?>(null)

    private val adaptador: NfcAdapter?
        get() = NfcAdapter.getDefaultAdapter(contexto)

    fun estado(): EstadoNfcMsg {
        val adaptador = adaptador ?: return EstadoNfcMsg.INDISPONIVEL
        return if (adaptador.isEnabled) EstadoNfcMsg.LIGADO else EstadoNfcMsg.DESLIGADO
    }

    // ---- Ciclo de vida da Activity -------------------------------------------------

    fun anexar(activity: Activity) {
        this.activity = activity
        readerModeLigado = false
        atualizarReaderMode()
    }

    /**
     * A Activity saiu. Numa troca de configuração (rotação, por exemplo) ela
     * volta logo, e a gravação pendente continua. Na saída definitiva,
     * [cancelarPendente] cancela a gravação.
     */
    fun desanexar(cancelarPendente: Boolean) {
        val atual = activity
        if (atual != null && readerModeLigado) adaptador?.disableReaderMode(atual)
        readerModeLigado = false
        activity = null
        if (cancelarPendente) concluir(falha(ErroGravacaoMsg.CANCELADA, "A Activity saiu"))
    }

    // ---- Leitura -------------------------------------------------------------------

    fun iniciarLeitura() {
        leituraLigada = true
        atualizarReaderMode()
    }

    fun pararLeitura() {
        leituraLigada = false
        atualizarReaderMode()
    }

    // ---- Gravação ------------------------------------------------------------------

    fun gravarNaProximaTag(payloadTexto: ByteArray, callback: (Result<ResultadoGravacaoMsg>) -> Unit) {
        when (estado()) {
            EstadoNfcMsg.INDISPONIVEL -> return callback(Result.success(falha(ErroGravacaoMsg.NFC_INDISPONIVEL)))
            EstadoNfcMsg.DESLIGADO -> return callback(Result.success(falha(ErroGravacaoMsg.NFC_DESLIGADO)))
            EstadoNfcMsg.LIGADO -> Unit
        }
        if (activity == null) {
            return callback(Result.success(falha(ErroGravacaoMsg.CANCELADA, "Sem Activity em primeiro plano")))
        }

        // O payload já vem codificado pelo Dart (byte de status + idioma +
        // texto). Aqui o Kotlin só monta o registro: TNF "well known", tipo
        // "T" (Text) e id vazio. Uma mensagem com um só registro gasta menos
        // bytes da tag.
        val registro = NdefRecord(NdefRecord.TNF_WELL_KNOWN, NdefRecord.RTD_TEXT, ByteArray(0), payloadTexto)
        val nova = GravacaoPendente(NdefMessage(registro), callback)

        // Um novo pedido substitui o anterior, que termina como cancelado.
        gravacaoPendente.getAndSet(nova)?.callback?.invoke(
            Result.success(falha(ErroGravacaoMsg.CANCELADA, "Substituída por um novo pedido")),
        )
        atualizarReaderMode()
    }

    fun cancelarGravacao() {
        concluir(falha(ErroGravacaoMsg.CANCELADA))
        atualizarReaderMode()
    }

    // ---- Reader Mode ---------------------------------------------------------------

    /**
     * Liga o Reader Mode só enquanto alguém precisa dele (leitura ligada ou
     * gravação pendente). Com o modo desligado, o Android trata a tag como
     * sempre (por exemplo, oferece outro app que lê NFC).
     */
    private fun atualizarReaderMode() {
        val atual = activity ?: return
        val adaptador = adaptador ?: return
        val precisa = leituraLigada || gravacaoPendente.get() != null
        if (precisa && !readerModeLigado) {
            adaptador.enableReaderMode(atual, ::aoDescobrirTag, FLAGS, extras())
            readerModeLigado = true
        } else if (!precisa && readerModeLigado) {
            adaptador.disableReaderMode(atual)
            readerModeLigado = false
        }
    }

    /** Thread binder. Uma gravação pendente tem prioridade sobre a leitura. */
    private fun aoDescobrirTag(tag: Tag) {
        val pendente = gravacaoPendente.getAndSet(null)
        if (pendente != null) {
            val resultado = gravar(tag, pendente.mensagem)
            principal.post {
                pendente.callback(Result.success(resultado))
                atualizarReaderMode()
            }
            return
        }

        val lida = TagNfcMsg(
            uid = tag.id ?: ByteArray(0),
            tecnologias = tag.techList.map { it.substringAfterLast('.') },
            payloadTexto = primeiroTexto(tag),
            timestampMs = System.currentTimeMillis(),
        )
        // A leitura pode ter sido desligada enquanto a tag chegava.
        principal.post { if (leituraLigada) aoLerTag(lida) }
    }

    /**
     * Payload do primeiro registro NDEF Text.
     *
     * Usa a mensagem em cache (`cachedNdefMessage`): o Android já leu o NDEF
     * quando descobriu a tag (porque não usamos `FLAG_READER_SKIP_NDEF_CHECK`).
     * Assim a leitura não faz `connect()` nem entrada e saída, e não lança
     * `IOException`. O registro de texto pode não ser o primeiro da mensagem
     * (outros apps gravam um registro de app Android antes, por exemplo).
     */
    private fun primeiroTexto(tag: Tag): ByteArray? =
        Ndef.get(tag)?.cachedNdefMessage?.records
            ?.firstOrNull { it.tnf == NdefRecord.TNF_WELL_KNOWN && it.type.contentEquals(NdefRecord.RTD_TEXT) }
            ?.payload

    /**
     * Grava a [mensagem] na tag. Roda na thread binder.
     *
     * - `Ndef`: a tag já está formatada para NDEF (o caso comum das NTAG21x).
     * - `NdefFormatable`: a tag é nova e aceita NDEF, mas ainda não foi
     *   formatada. `format()` formata e grava num só passo.
     * - Nenhum dos dois: a tag não aceita NDEF neste celular (por exemplo, uma
     *   MIFARE Classic num celular sem o chip da NXP).
     *
     * O app não bloqueia a tag (`makeReadOnly`), para poder gravar de novo se
     * a sala mudar de código. Num sistema real, considere bloquear ou usar a
     * senha da NTAG21x, para ninguém trocar a tag da porta.
     */
    private fun gravar(tag: Tag, mensagem: NdefMessage): ResultadoGravacaoMsg {
        val ndef = Ndef.get(tag)
        val formatavel = if (ndef == null) NdefFormatable.get(tag) else null
        return try {
            when {
                ndef != null -> usar(ndef) {
                    // `isWritable` e `maxSize` vêm do cache: não precisam de
                    // connect(). Testar antes evita uma escrita que falharia.
                    if (!ndef.isWritable) return@usar falha(ErroGravacaoMsg.SOMENTE_LEITURA)
                    val tamanho = mensagem.byteArrayLength
                    if (tamanho > ndef.maxSize) {
                        return@usar falha(ErroGravacaoMsg.SEM_ESPACO, "Mensagem de $tamanho bytes, tag de ${ndef.maxSize}")
                    }
                    ndef.connect()
                    ndef.writeNdefMessage(mensagem)
                    sucesso(tag)
                }
                formatavel != null -> usar(formatavel) {
                    formatavel.connect()
                    formatavel.format(mensagem)
                    sucesso(tag)
                }
                else -> falha(ErroGravacaoMsg.TAG_INCOMPATIVEL, tag.techList.joinToString())
            }
        } catch (e: TagLostException) {
            // TagLostException é uma IOException: este catch precisa vir antes.
            // É o erro mais comum: o operador afasta o celular cedo demais.
            falha(ErroGravacaoMsg.TAG_PERDIDA, e.message)
        } catch (e: IOException) {
            falha(ErroGravacaoMsg.FALHA_DE_COMUNICACAO, e.message)
        } catch (e: FormatException) {
            // Mensagem NDEF malformada. Com o payload montado pelo Dart, isso
            // indica um bug; o Dart recebe o detalhe para o log.
            falha(ErroGravacaoMsg.FALHA_DE_COMUNICACAO, e.message)
        } catch (e: SecurityException) {
            // O Android lança SecurityException ("Tag is out of date") quando
            // a tag saiu e o objeto `Tag` ficou velho.
            falha(ErroGravacaoMsg.TAG_PERDIDA, e.message)
        }
    }

    /** Como o `use` do Kotlin, mas um erro no `close()` não troca o resultado. */
    private inline fun <T : Closeable> usar(recurso: T, bloco: () -> ResultadoGravacaoMsg): ResultadoGravacaoMsg =
        try {
            bloco()
        } finally {
            runCatching { recurso.close() }
        }

    private fun concluir(resultado: ResultadoGravacaoMsg) {
        gravacaoPendente.getAndSet(null)?.callback?.invoke(Result.success(resultado))
    }

    private fun sucesso(tag: Tag) = ResultadoGravacaoMsg(uid = tag.id)

    private fun falha(erro: ErroGravacaoMsg, detalhe: String? = null) =
        ResultadoGravacaoMsg(erro = erro, detalhe = detalhe)

    private companion object {
        /**
         * As tecnologias de rádio que o modo procura. As tags de sala são
         * NFC-A (NTAG21x, MIFARE Ultralight). B, F (FeliCa) e V (ISO 15693)
         * entram para aceitar outras tags NDEF. `FLAG_READER_NFC_BARCODE`
         * (Kovio) fica de fora.
         *
         * Flags que **não** usamos:
         * - `FLAG_READER_SKIP_NDEF_CHECK`: sem a checagem, o Android não lê o
         *   NDEF e o `cachedNdefMessage` vem nulo.
         * - `FLAG_READER_NO_PLATFORM_SOUNDS`: o som do sistema confirma ao
         *   operador que a tag foi lida, sem olhar a tela.
         */
        const val FLAGS = NfcAdapter.FLAG_READER_NFC_A or
            NfcAdapter.FLAG_READER_NFC_B or
            NfcAdapter.FLAG_READER_NFC_F or
            NfcAdapter.FLAG_READER_NFC_V

        /**
         * O Android testa de tempos em tempos se a tag ainda está no campo
         * (presence check). Um intervalo maior gera menos comandos de rádio
         * com a tag parada no campo. O custo: o Android demora até 1 s para
         * notar que a tag saiu, e este app não precisa desse instante.
         */
        fun extras() = Bundle().apply {
            putInt(NfcAdapter.EXTRA_READER_PRESENCE_CHECK_DELAY, 1000)
        }
    }
}
