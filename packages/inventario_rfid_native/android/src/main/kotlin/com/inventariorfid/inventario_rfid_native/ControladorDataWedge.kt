package com.inventariorfid.inventario_rfid_native

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import java.io.Serializable

/**
 * Leitura em massa (RFID UHF e código de barras) pelo **DataWedge** dos
 * coletores Zebra, com a saída por Intent (broadcast).
 *
 * Fonte: documentação do DataWedge da Zebra, em techdocs.zebra.com:
 * - Intent Output: `/datawedge/latest/guide/output/intent/`
 * - RFID Input: `/datawedge/latest/guide/input/rfid/`
 * - SET_CONFIG: `/datawedge/latest/guide/api/setconfig/`
 * - SOFT_RFID_TRIGGER: `/datawedge/latest/guide/api/softrfidtrigger/`
 *
 * ## Por que o DataWedge, e não o SDK (EMDK / RFID API3)
 *
 * O DataWedge já vem instalado em todo coletor Zebra e fala com o app por
 * Intents. O app não leva AAR da Zebra, não precisa de um repositório Maven
 * privado e compila em qualquer máquina. O SDK dá mais controle (potência por
 * leitura, filtros, localização de tag), mas prende o build à Zebra. Veja o
 * ADR 0003.
 *
 * ## Ciclo de vida do receiver
 *
 * O receiver fica registrado só enquanto a Activity está visível
 * (`onStart`..`onStop`) **e** o Dart escuta o stream. O DataWedge troca de
 * perfil conforme o app em primeiro plano: com outro app na frente, o perfil
 * deste app não está ativo e nenhuma Intent chega. Um receiver registrado em
 * segundo plano só gastaria memória.
 *
 * O registro é dinâmico (no código), e não no manifesto. Desde o Android 8,
 * um receiver do manifesto não recebe broadcasts implícitos de outros apps, e
 * a Intent do DataWedge é implícita (só tem a action).
 *
 * ## `RECEIVER_EXPORTED`
 *
 * Desde o Android 13 (API 33), o registro dinâmico declara se outros apps
 * podem enviar broadcasts ao receiver. Com o targetSdk 34 ou mais novo, o
 * Android lança `SecurityException` se o app não declara. Aqui o receiver
 * **precisa** ser `RECEIVER_EXPORTED`: quem envia a Intent é outro app
 * (`com.symbol.datawedge`). Com `RECEIVER_NOT_EXPORTED`, o Android entrega só
 * broadcasts do próprio app, e nenhuma leitura chegaria.
 *
 * O custo: qualquer app instalado pode enviar uma leitura falsa com a mesma
 * action. A action tem o `applicationId` do app (ruim de adivinhar por
 * acaso), e uma leitura falsa só muda a contagem na tela. Para um sistema com
 * risco real, use o `intent_component_info` do DataWedge (entrega explícita,
 * com a assinatura do app) ou o SDK.
 *
 * O `ContextCompat.registerReceiver` aplica a flag só no Android 13 ou mais
 * novo, e ignora a flag nas versões anteriores.
 *
 * ## Testar sem aparelho Zebra (emulador ou celular)
 *
 * O receiver é exportado, então o `adb` (usuário shell) pode simular o
 * DataWedge. Com o flavor `dev`, o `applicationId` termina em `.dev`:
 *
 * ```
 * adb shell am broadcast -a com.inventariorfid.inventario_rfid_app.dev.DATAWEDGE \
 *   --es com.symbol.datawedge.source rfid \
 *   --es com.symbol.datawedge.data_string E28011700000020000000001
 * ```
 *
 * Vários EPCs numa Intent só (como o RFID real entrega, um por linha). O `\$`
 * faz o `printf` rodar no shell do aparelho, que cria a quebra de linha real:
 *
 * ```
 * adb shell "am broadcast -a com.inventariorfid.inventario_rfid_app.dev.DATAWEDGE \
 *   --es com.symbol.datawedge.source rfid \
 *   --es com.symbol.datawedge.data_string \"\$(printf 'E28011700000020000000001\nE28011700000020000000002')\""
 * ```
 *
 * Um código de barras: troque `rfid` por `scanner` e adicione
 * `--es com.symbol.datawedge.label_type LABEL-TYPE-CODE128`.
 *
 * ## Threads
 *
 * Tudo roda na main thread: o Pigeon, os callbacks do ciclo de vida e o
 * `onReceive` (o receiver é registrado sem `Handler` próprio). Por isso não há
 * sincronização.
 */
internal class ControladorDataWedge(
    private val contexto: Context,
    aoEmitirLote: (LoteDataWedgeMsg) -> Unit,
) : DefaultLifecycleObserver {

    /**
     * A action das Intents de saída. Ela usa o `applicationId`: os flavors
     * `dev` e `prod` instalados juntos têm actions e perfis separados.
     */
    private val acaoDeSaida = "${contexto.packageName}.DATAWEDGE"

    /** Um pacote só pode estar associado a um perfil do DataWedge. */
    private val nomeDoPerfil = "InventarioRfid ${contexto.packageName}"

    private val principal = Handler(Looper.getMainLooper())

    private val agrupador = AgrupadorPorJanela<LeituraDataWedgeMsg>(
        janelaMs = JANELA_MS,
        maximo = MAXIMO_POR_LOTE,
        agendar = { atraso, acao -> principal.postDelayed(acao, atraso) },
        cancelar = principal::removeCallbacks,
        aoEmitir = { leituras -> aoEmitirLote(LoteDataWedgeMsg(leituras)) },
    )

    private var lifecycleOwner: LifecycleOwner? = null
    private var visivel = false
    private var ouvinteNoDart = false
    private var registrado = false
    private var lendo = false
    private var perfilConfigurado = false

    private val receptor = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == acaoDeSaida) agrupador.adicionar(ler(intent))
        }
    }

    /**
     * Procura o pacote do DataWedge.
     *
     * Armadilha do Android 11 (API 30): a "visibilidade de pacotes" esconde
     * os outros apps. Sem o `<queries>` com `com.symbol.datawedge` no
     * manifesto do plugin, o `getPackageInfo` lança `NameNotFoundException`
     * mesmo num coletor Zebra. O `<queries>` com um pacote só é melhor que a
     * permissão `QUERY_ALL_PACKAGES`, que a Play Store restringe.
     */
    fun disponivel(): Boolean = try {
        val pm = contexto.packageManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(PACOTE_DATAWEDGE, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(PACOTE_DATAWEDGE, 0)
        }
        true
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }

    // ---- Ciclo de vida -------------------------------------------------------------

    /** O `addObserver` chama `onStart` na hora se a Activity já está visível. */
    fun anexar(activity: Activity) {
        val owner = activity as? LifecycleOwner ?: return
        lifecycleOwner = owner
        owner.lifecycle.addObserver(this)
    }

    /** O `removeObserver` não chama `onStop`: o controlador desliga sozinho. */
    fun desanexar() {
        lifecycleOwner?.lifecycle?.removeObserver(this)
        lifecycleOwner = null
        ficarInvisivel()
    }

    override fun onStart(owner: LifecycleOwner) {
        visivel = true
        atualizarReceiver()
        // Volta a ler se o operador saiu do app com a leitura ligada.
        if (lendo) enviarGatilhos(INICIAR)
    }

    override fun onStop(owner: LifecycleOwner) = ficarInvisivel()

    private fun ficarInvisivel() {
        if (!visivel) return
        visivel = false
        // O leitor RFID não fica ligado com o app fora da tela: gasta bateria
        // e as leituras não chegariam (o perfil deste app não está ativo).
        if (lendo) enviarGatilhos(PARAR)
        atualizarReceiver()
    }

    /** O Dart começou ou parou de escutar o stream `lotesDataWedge`. */
    fun aoMudarOuvinte(escutando: Boolean) {
        ouvinteNoDart = escutando
        atualizarReceiver()
    }

    fun liberar() {
        desanexar()
        ouvinteNoDart = false
        atualizarReceiver()
    }

    private fun atualizarReceiver() {
        val precisa = visivel && ouvinteNoDart
        if (precisa && !registrado) {
            val filtro = IntentFilter(acaoDeSaida).apply {
                // Uma Intent com categoria só casa com um filtro que tem a
                // mesma categoria. O perfil usa DEFAULT (veja configurarPerfil).
                // A Intent sem categoria (o `adb`, por exemplo) também casa.
                addCategory(Intent.CATEGORY_DEFAULT)
            }
            ContextCompat.registerReceiver(contexto, receptor, filtro, ContextCompat.RECEIVER_EXPORTED)
            registrado = true
        } else if (!precisa && registrado) {
            // Entrega o lote pendente antes de sair, para não perder leituras.
            agrupador.descarregar()
            contexto.unregisterReceiver(receptor)
            registrado = false
        }
    }

    // ---- Leitura -------------------------------------------------------------------

    fun iniciarLeitura() {
        if (!disponivel()) return
        if (!perfilConfigurado) {
            configurarPerfil()
            perfilConfigurado = true
        }
        lendo = true
        if (visivel) enviarGatilhos(INICIAR)
    }

    fun pararLeitura() {
        lendo = false
        if (disponivel()) enviarGatilhos(PARAR)
    }

    /**
     * Só o RFID liga por software. O código de barras usa o gatilho físico do
     * coletor: um `START_SCANNING` do scanner lê um código só e desliga o
     * feixe, o que não combina com o botão "Iniciar leitura" da conferência.
     *
     * Num coletor sem o RFID, o DataWedge ignora o `SOFT_RFID_TRIGGER` (o
     * resultado seria `INPUT_NOT_ENABLED`), e o gatilho físico do scanner
     * continua a funcionar.
     */
    private fun enviarGatilhos(valor: String) {
        enviarComando(EXTRA_SOFT_RFID_TRIGGER, valor)
        if (valor == PARAR) enviarComando(EXTRA_SOFT_SCAN_TRIGGER, PARAR)
    }

    /** Os extras crus. Quem separa e normaliza os EPCs é o Dart. */
    private fun ler(intent: Intent) = LeituraDataWedgeMsg(
        source = intent.getStringExtra(EXTRA_SOURCE),
        labelType = intent.getStringExtra(EXTRA_LABEL_TYPE),
        dataString = intent.getStringExtra(EXTRA_DATA_STRING),
        decodeData = decodeData(intent),
        timestampMs = System.currentTimeMillis(),
    )

    /**
     * O `decode_data` é um `List<byte[]>` serializado. O `IntentCompat`
     * contorna o `getSerializableExtra(String, Class)` com defeito do
     * Android 13. Um extra com outro tipo (uma Intent falsa) vira lista vazia.
     */
    private fun decodeData(intent: Intent): List<ByteArray> {
        val bruto = runCatching {
            IntentCompat.getSerializableExtra(intent, EXTRA_DECODE_DATA, Serializable::class.java)
        }.getOrNull()
        return (bruto as? List<*>)?.filterIsInstance<ByteArray>().orEmpty()
    }

    // ---- DataWedge API -------------------------------------------------------------

    /**
     * Cria (ou atualiza) o perfil deste app com a DataWedge API `SET_CONFIG`.
     *
     * - `CONFIG_MODE = CREATE_IF_NOT_EXIST`: cria o perfil na primeira vez e
     *   aplica a configuração. O app não depende de alguém criar o perfil à
     *   mão no coletor.
     * - `APP_LIST`: associa o perfil ao pacote do app, em todas as Activities.
     *   O DataWedge ativa o perfil quando o app vem para o primeiro plano.
     * - `RESET_CONFIG = true` em cada plugin: o perfil fica igual ao código,
     *   mesmo que alguém mude o perfil à mão.
     * - `KEYSTROKE` desligado: sem isso, o DataWedge também "digita" cada EPC
     *   no campo de texto com foco.
     * - Vários plugins num `PLUGIN_CONFIG` só (`ArrayList<Bundle>`). Segundo a
     *   documentação, o DataWedge 6.5 ou mais antigo precisa de uma Intent por
     *   plugin. Os coletores com RFID têm versões bem mais novas.
     *
     * Decisão: o app não liga o `rfid_filter_duplicate_tags` do DataWedge. A
     * regra de duplicados fica no Dart (ADR 0003), e o total de leituras com
     * as repetidas ajuda a calibrar a potência da antena.
     */
    private fun configurarPerfil() {
        val app = Bundle().apply {
            putString("PACKAGE_NAME", contexto.packageName)
            putStringArray("ACTIVITY_LIST", arrayOf("*"))
        }
        val plugins = arrayListOf(
            plugin("BARCODE", "scanner_input_enabled" to "true", "scanner_selection" to "auto"),
            plugin("RFID", "rfid_input_enabled" to "true"),
            plugin(
                "INTENT",
                "intent_output_enabled" to "true",
                "intent_action" to acaoDeSaida,
                "intent_category" to Intent.CATEGORY_DEFAULT,
                "intent_delivery" to INTENT_DELIVERY_BROADCAST,
            ),
            plugin("KEYSTROKE", "keystroke_output_enabled" to "false"),
        )
        val config = Bundle().apply {
            putString("PROFILE_NAME", nomeDoPerfil)
            putString("PROFILE_ENABLED", "true")
            putString("CONFIG_MODE", "CREATE_IF_NOT_EXIST")
            putParcelableArray("APP_LIST", arrayOf(app))
            putParcelableArrayList("PLUGIN_CONFIG", plugins)
        }
        contexto.sendBroadcast(comando().putExtra(EXTRA_SET_CONFIG, config))
    }

    private fun plugin(nome: String, vararg parametros: Pair<String, String>) = Bundle().apply {
        putString("PLUGIN_NAME", nome)
        putString("RESET_CONFIG", "true")
        putBundle("PARAM_LIST", Bundle().apply { parametros.forEach { (k, v) -> putString(k, v) } })
    }

    private fun enviarComando(extra: String, valor: String) {
        contexto.sendBroadcast(comando().putExtra(extra, valor))
    }

    /**
     * Uma Intent explícita para o DataWedge (`setPackage`). Assim, nenhum
     * outro app recebe a configuração do perfil, e o limite de broadcasts
     * implícitos do Android 8 não se aplica.
     */
    private fun comando() = Intent(ACAO_API).setPackage(PACOTE_DATAWEDGE)

    private companion object {
        const val PACOTE_DATAWEDGE = "com.symbol.datawedge"
        const val ACAO_API = "com.symbol.datawedge.api.ACTION"
        const val EXTRA_SET_CONFIG = "com.symbol.datawedge.api.SET_CONFIG"
        const val EXTRA_SOFT_SCAN_TRIGGER = "com.symbol.datawedge.api.SOFT_SCAN_TRIGGER"
        const val EXTRA_SOFT_RFID_TRIGGER = "com.symbol.datawedge.api.SOFT_RFID_TRIGGER"
        const val INICIAR = "START_SCANNING"
        const val PARAR = "STOP_SCANNING"

        /** `intent_delivery`: 0 = startActivity, 1 = startService, 2 = broadcast. */
        const val INTENT_DELIVERY_BROADCAST = "2"

        const val EXTRA_SOURCE = "com.symbol.datawedge.source"
        const val EXTRA_LABEL_TYPE = "com.symbol.datawedge.label_type"
        const val EXTRA_DATA_STRING = "com.symbol.datawedge.data_string"
        const val EXTRA_DECODE_DATA = "com.symbol.datawedge.decode_data"

        /**
         * 150 ms: a tela atualiza umas 6 vezes por segundo, rápido para o
         * operador. Com 300 Intents por segundo, cada lote tem umas 45.
         */
        const val JANELA_MS = 150L

        /**
         * Limite de Intents por lote, para a mensagem do Pigeon não ficar
         * grande demais. Uma Intent do RFID pode ter vários EPCs.
         */
        const val MAXIMO_POR_LOTE = 500
    }
}
