# ADR 0003 — Leitura em massa com Intents do DataWedge, lotes no Kotlin e duplicados no Dart

- **Status:** aceito
- **Data:** 2026-11-29

## Contexto

Na Fase 3, o app lê os itens com o coletor Zebra: RFID UHF (centenas de tags por segundo) e o scanner de código de barras. A decisão tem 3 partes: como o app fala com o leitor, onde as leituras viram lotes e onde os duplicados são removidos.

Fonte: documentação do DataWedge da Zebra, em techdocs.zebra.com (páginas "Intent Output", "RFID Input", "SET_CONFIG" e "SOFT_RFID_TRIGGER").

## Decisão

1. **DataWedge com saída por Intent, e não o SDK (EMDK / RFID API3).**
   - O DataWedge já vem em todo coletor Zebra. O app não leva AAR da Zebra nem um repositório Maven privado, e o build roda em qualquer máquina (e no CI).
   - O mesmo caminho serve para o RFID e para o scanner.
   - O app cria o próprio perfil com a DataWedge API (`SET_CONFIG`, `CONFIG_MODE = CREATE_IF_NOT_EXIST`): o perfil fica associado ao pacote do app, com o Intent output ligado (`intent_delivery = 2`, broadcast), o keystroke desligado e as entradas BARCODE e RFID ligadas.
   - A action de saída é `<applicationId>.DATAWEDGE`. Os flavors `dev` e `prod` têm actions e perfis separados.
   - "Iniciar leitura" envia o `SOFT_RFID_TRIGGER` (`START_SCANNING`). "Parar" envia `STOP_SCANNING` ao RFID e ao `SOFT_SCAN_TRIGGER`. O código de barras usa o gatilho físico.
2. **`BroadcastReceiver` dinâmico, `RECEIVER_EXPORTED`, ligado ao ciclo de vida.**
   - Exportado, porque quem envia é outro app (`com.symbol.datawedge`). Com `RECEIVER_NOT_EXPORTED`, nenhuma leitura chegaria. Desde o Android 13, o registro precisa declarar a flag (com o targetSdk 34 ou mais novo, o Android lança `SecurityException` sem ela).
   - Registrado só entre o `onStart` e o `onStop` da Activity, e só enquanto o Dart escuta o stream. O DataWedge entrega ao perfil do app em primeiro plano: em segundo plano, o receiver não receberia nada.
   - O `<queries>` com o pacote `com.symbol.datawedge` (no manifesto do plugin) deixa o `PackageManager` ver o DataWedge no Android 11 ou mais novo. Sem o pacote, o app mostra uma mensagem e não abre a conferência.
3. **Lotes no Kotlin, por uma janela fixa de 150 ms (`AgrupadorPorJanela`).**
   - Um evento do `EventChannel` por Intent custa serialização, troca de thread e uma reconstrução da UI. Com centenas de Intents por segundo, a UI perde quadros.
   - A janela começa na primeira Intent e fecha 150 ms depois. Um debounce nunca entregaria nada numa leitura contínua. Um lote também sai na hora com 500 Intents.
   - O trade-off: até 150 ms de atraso na tela, que o operador não percebe.
4. **O Kotlin entrega os extras crus. O Dart interpreta.** O `_core` (`interpretarDataWedge`) separa os EPCs por linha, usa o `data_string` (e o `decode_data` só como reserva), normaliza o EPC (`normalizarEpc`: hex maiúsculo, sem espaços) e ignora as origens que não são `rfid` nem `scanner`.
5. **Os duplicados saem só na `SessaoDeConferencia`.** É a mesma regra das Fases 1 e 2: o `Set` dos códigos da sessão. O Kotlin, o adaptador e o filtro `rfid_filter_duplicate_tags` do DataWedge não removem repetidos.

## Alternativas descartadas

- **SDK EMDK / RFID API3:** mais controle (potência por leitura, filtros, localizar uma tag pelo RSSI), mas prende o build a bibliotecas da Zebra. Fica para quando o app precisar desses recursos.
- **Lotes no Dart:** o Dart agruparia com um `Stream.bufferTime`, mas o custo por evento na ponte já teria acontecido. O lote precisa ser feito antes da ponte.
- **Duplicados no Kotlin (um `Set` por janela):** diminui o tamanho do lote, mas cria uma segunda regra, que valeria só dentro de uma janela. E o total de leituras com as repetidas ajuda a calibrar a potência da antena.
- **Receiver no manifesto:** desde o Android 8, ele não recebe broadcasts implícitos de outros apps.

## Consequências

- Qualquer app pode enviar uma leitura falsa com a mesma action (o receiver é exportado). O risco aqui é baixo: a leitura só muda a contagem. Para um risco real, use o `intent_component_info` do DataWedge ou o SDK.
- O `ControladorDataWedge` não tem teste automático: ele precisa do Android. O `AgrupadorPorJanela` não depende do Android e pode ganhar um teste JVM.
- A configuração real do perfil, o gatilho do RFID e o formato exato do `decode_data` no RFID precisam de teste num coletor Zebra.
- Sem coletor, simule uma leitura com o `adb` (o flavor `dev` usa o `applicationId` com `.dev`):

  ```
  adb shell am broadcast -a com.inventariorfid.inventario_rfid_app.dev.DATAWEDGE \
    --es com.symbol.datawedge.source rfid \
    --es com.symbol.datawedge.data_string E28011700000020000000001
  ```

  O KDoc do `ControladorDataWedge.kt` mostra também o comando com vários EPCs numa Intent.
