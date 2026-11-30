# ADR 0004 — Offline-first com Drift, fila de envio idempotente e worker em primeiro plano

- **Status:** aceito
- **Data:** 2026-11-30

## Contexto

Na Fase 4, o app precisa funcionar sem rede. O almoxarifado e o subsolo muitas vezes não têm Wi-Fi, e o coletor fica dias sem sinal. A decisão tem 6 partes: onde a conferência fica, como ela sobrevive ao app fechado, como o envio acontece, quando o envio roda, para onde ele vai e em qual formato.

## Decisão

1. **Offline-first: o banco local é a fonte da verdade.**
   - A conferência vai para o SQLite (Drift) desde o "Iniciar leitura", com o estado "em andamento". A tela lê o banco, e não o servidor.
   - O envio é uma consequência da conclusão, e não uma condição. O operador conclui sem rede, e o app envia depois.
   - O banco guarda **uma linha por código lido** (`LeituraRegistrada`: origem e hora da primeira leitura, RSSI e o número de vezes), e não cada leitura crua. O RFID lê a mesma tag centenas de vezes.
   - Durante a leitura, o app grava no máximo uma vez por segundo, e sempre ao parar, ao concluir e no `onHide` do ciclo de vida. Um app morto perde no máximo o último segundo.
2. **Retomada.** Uma conferência sem data de fim é "em andamento". A tela inicial mostra a mais recente, com "Retomar" e "Descartar". A conferência volta **parada** (`SessaoDeConferencia.retomada`), e o operador toca em "Continuar".
3. **Fila de envio com regras puras no `_core`.**
   - Estados: `pendente → enviando → enviado`, ou `→ falhou`.
   - O `ItemDaFila` é imutável. Cada transição é uma função pura, testada com `dart test`, sem relógio nem banco.
   - A conclusão salva a conferência e o item da fila numa única transação. Sem ela, um app fechado entre os 2 passos deixaria uma conferência concluída que nunca seria enviada.
   - Um item "enviando" no início de uma rodada é de um processo que morreu no meio do envio. Ele volta para "pendente".
4. **Chave de idempotência.**
   - O aparelho gera um UUID v4 (`gerarUuidV4`, com `Random.secure`) quando a conferência entra na fila. A chave não muda nas tentativas.
   - O servidor guarda as chaves. Uma chave conhecida volta como "duplicado" (HTTP 200), e o servidor não cria uma 2ª conferência. A mesma chave com outro conteúdo volta como HTTP 422.
   - O cenário que a chave resolve: o servidor gravou, mas a resposta se perdeu (timeout, troca de antena). O app tenta de novo. Sem a chave, o servidor teria 2 cópias.
   - O cabeçalho `Idempotency-Key` e os códigos 409 e 422 seguem o rascunho da IETF "The Idempotency-Key HTTP Header Field" (draft-ietf-httpapi-idempotency-key-header).
5. **Backoff exponencial com full jitter e limite de tentativas.**
   - O atraso é um sorteio entre 0 e `min(15 min, 5 s × 2^(n-1))`. Depois de 8 tentativas, o item vai para "falhou".
   - O jitter espalha as tentativas dos coletores que voltam à rede juntos. Fonte: Marc Brooker, "Exponential Backoff And Jitter", AWS Architecture Blog (2015).
   - Só as falhas temporárias (sem rede, timeout, 408, 409, 429, 5xx) voltam para a fila. Um 4xx vai direto para "falhou": o mesmo pedido teria a mesma resposta.
   - O botão "sincronizar agora" ignora o backoff e tira os itens de "falhou", com as tentativas zeradas e a mesma chave.
6. **Worker em primeiro plano; `workmanager` fora desta fase.**
   - O `SincronizacaoNotifier` (Riverpod) roda enquanto o app está aberto. Ele chama o `Sincronizador` do `_core` ao abrir o app, quando a rede volta (`connectivity_plus`), no timer do backoff, no `onResume` e no botão.
   - Sem rede, os gatilhos automáticos não rodam: uma tentativa sem rede gastaria uma tentativa do limite. O botão roda sempre.
   - O sinal de rede é só um gatilho. Ter rede não é ter internet (um Wi-Fi com portal de login conta como rede). O resultado real vem do envio.
7. **Servidor falso até a Fase 5 ou 6.**
   - Ainda não existe um backend. O flavor `dev` usa o `ServidorDeConferenciasFake` do `_core`, em memória, com latência e chances de falha, timeout e resposta perdida configuráveis por `--dart-define` (`SERVIDOR_FALSO_LATENCIA_MS`, `SERVIDOR_FALSO_FALHAS_PCT`, `SERVIDOR_FALSO_TIMEOUT_PCT` e `SERVIDOR_FALSO_PERDIDAS_PCT`).
   - O flavor `prod` usa o `ServidorDeConferenciasHttp` (`package:http`), com a URL de `--dart-define=URL_DO_SERVIDOR`. O padrão usa o domínio `.invalid` (RFC 2606), que nunca resolve.
   - O servidor falso guarda o JSON, e não o objeto. Assim, o envio falso também passa pelo formato.
8. **Formato JSON versionado, compartilhado com o painel web.**
   - O `_core` codifica e decodifica (`codificarConferencia`, `decodificarConferencia`). O campo `formato` tem a versão (hoje 1).
   - Um campo novo e opcional não muda a versão: o leitor ignora os campos desconhecidos. Remover um campo ou mudar o tipo muda a versão, e o leitor recusa uma versão maior (`VersaoNaoSuportada`).
   - Os nomes dos enums no JSON são fixos (`codigo_de_barras`, `em_andamento`), e não o `enum.name` do Dart.
   - As datas saem em UTC, com milissegundos. No navegador, o `DateTime` do Dart não tem microssegundos.
   - O bloco `resumo` (faltando, sobrando, totais) é redundante. O leitor do `_core` ignora o bloco e recalcula, para os números nunca ficarem diferentes dos dados.
9. **Migração versionada com o `drift_dev make-migrations`.**
   - A versão 1 do esquema tem as conferências e as leituras. A versão 2 cria a fila de envio.
   - O comando salva o esquema de cada versão em `app/drift_schemas/` e gera os passos (`banco_local.steps.dart`) e o teste de migração (`app/test/drift/`). O teste cria o banco com o esquema salvo da v1, migra e compara com o esquema salvo da v2. Ele também confere que os dados da v1 continuam no banco.

## Alternativas descartadas

- **`workmanager` para o envio em segundo plano:** fica para uma fase futura, pelos motivos abaixo.
  - O WorkManager não garante a hora. O intervalo mínimo de uma tarefa periódica é de 15 minutos, e no Doze o Android adia as tarefas para as janelas de manutenção (fonte: developer.android.com, "Schedule tasks with WorkManager" e "Optimize for Doze and App Standby"). Para um coletor que o operador usa com o app aberto, o worker em primeiro plano já envia na hora em que a rede volta.
  - A tarefa roda num 2º isolate, com outra `FlutterEngine`. Esse isolate abriria outra conexão com o mesmo arquivo do SQLite. As consultas `watch` do isolate da UI não veriam as mudanças, e as 2 conexões disputariam o arquivo ("database is locked"). A solução é o `DriftNativeOptions(shareAcrossIsolates: true)` do `drift_flutter`, que compartilha uma conexão pelo `IsolateNameServer`, mas só quando os 2 isolates estão no mesmo processo.
  - Com 2 isolates enviando, a regra "um item 'enviando' no início da rodada é de um processo morto" fica errada. Ela precisaria de um lease (dono e prazo do envio) no item da fila.
  - Sem backend real, o ganho ainda não paga essa complexidade. O `Sincronizador` está no `_core` e não sabe quem o chama: um callback do `workmanager` pode chamar o mesmo código depois.
- **Um registro por leitura crua no banco:** o mesmo conteúdo com centenas de linhas repetidas por tag. O total de leituras continua certo com a coluna `vezes`.
- **O id da conferência como chave de idempotência:** funcionaria hoje. Uma chave separada permite, no futuro, reenviar uma versão corrigida da mesma conferência com outra chave.
- **Gravar a cada lote de leituras:** um lote a cada 150 ms (ADR 0003) ocuparia o banco sem ganho real. Um `Timer` de gravação também foi descartado: a gravação acontece no próximo lote depois de 1 s, e o fim da leitura fica para o `parar`, o `concluir` e o `onHide`.
- **`InsertMode.replace` para gravar a conferência:** o SQLite apaga a linha e insere outra, e o `ON DELETE CASCADE` apagaria as leituras e o item da fila. O repositório usa `INSERT ... ON CONFLICT DO UPDATE`.

## Consequências

- O app funciona sem rede do início ao fim, e a fila aparece na tela "Conferências salvas", com o estado de cada envio e o botão "sincronizar agora".
- Com o app fechado, nada é enviado. O envio continua na próxima abertura.
- O Doze e o congelamento do processo podem atrasar o timer do backoff com o app em segundo plano. O `onResume` compensa.
- O timeout do `Sincronizador` (10 s) não cancela o pedido HTTP. O servidor pode receber depois que o app desistiu. A chave de idempotência cobre esse caso.
- O backend (Fase 5 ou 6) precisa seguir o contrato do `ServidorDeConferenciasHttp`: `POST /conferencias`, o cabeçalho `Idempotency-Key`, 201 para uma conferência nova e 200 para uma repetição.
- O `_core` continua em Dart puro e compila para a web: sem `dart:io`, sem Drift e sem bit shifts acima de 32 bits.
- Os testes do app usam o `RepositorioDeConferenciasEmMemoria` nas telas e o Drift com `NativeDatabase.memory()` no teste do repositório e no teste de migração.
- A conferência não tem operador. O campo `operador` já existe no formato, como opcional, para o login futuro não mudar a versão do JSON.
