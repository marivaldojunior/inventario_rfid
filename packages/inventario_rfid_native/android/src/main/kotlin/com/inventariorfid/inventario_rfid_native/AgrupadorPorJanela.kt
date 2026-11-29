package com.inventariorfid.inventario_rfid_native

/**
 * Junta os itens que chegam numa janela de tempo curta e entrega todos num
 * lote só.
 *
 * ## Por que agrupar no Kotlin
 *
 * Um leitor RFID UHF lê centenas de tags por segundo. Com o "Tag read
 * duration" do DataWedge em 0, cada tag pode chegar numa Intent própria. Um
 * evento do `EventChannel` por Intent custa uma serialização do Pigeon, uma
 * mensagem na plataforma e uma reconstrução da UI no Dart. Com 300 eventos
 * por segundo, a UI perde quadros.
 *
 * O trade-off: a janela atrasa a leitura em até [janelaMs]. Com 150 ms, o
 * operador não percebe o atraso (a tela atualiza umas 6 vezes por segundo), e
 * o Dart recebe poucos eventos grandes em vez de muitos eventos pequenos.
 *
 * ## Janela fixa, e não debounce
 *
 * A janela começa no **primeiro** item e fecha [janelaMs] depois, mesmo que
 * cheguem mais itens. Um debounce (esperar uma pausa sem itens) nunca
 * entregaria nada durante uma leitura contínua, porque as tags não param de
 * chegar. A janela fixa limita o atraso máximo.
 *
 * O [maximo] é uma segunda proteção: um lote muito grande vira uma mensagem
 * grande do Pigeon. Ao chegar no máximo, o lote sai na hora.
 *
 * O agrupador **não** remove duplicados. O Dart decide o que é repetido
 * (ADR 0003), e o total de leituras (com as repetidas) ajuda a calibrar a
 * potência da antena.
 *
 * A classe não depende do Android: [agendar] e [cancelar] vêm de fora (um
 * `Handler` no app, um relógio falso num teste).
 *
 * Não é thread-safe: chame tudo na mesma thread (a main thread no plugin).
 */
internal class AgrupadorPorJanela<T>(
    private val janelaMs: Long,
    private val maximo: Int,
    private val agendar: (atrasoMs: Long, acao: Runnable) -> Unit,
    private val cancelar: (acao: Runnable) -> Unit,
    private val aoEmitir: (List<T>) -> Unit,
) {
    private var pendentes = ArrayList<T>()
    private var janelaAberta = false
    private val fecharJanela = Runnable { descarregar() }

    fun adicionar(item: T) {
        pendentes.add(item)
        if (pendentes.size >= maximo) {
            descarregar()
        } else if (!janelaAberta) {
            janelaAberta = true
            agendar(janelaMs, fecharJanela)
        }
    }

    /** Entrega o que está pendente agora. Sem itens, não emite nada. */
    fun descarregar() {
        if (janelaAberta) {
            cancelar(fecharJanela)
            janelaAberta = false
        }
        if (pendentes.isEmpty()) return
        val lote = pendentes
        // Uma lista nova, e não `clear()`: o lote emitido não muda depois.
        pendentes = ArrayList()
        aoEmitir(lote)
    }
}
