# ADR 0002 — NFC com Reader Mode e tag da sala em NDEF Text

- **Status:** aceito
- **Data:** 2026-11-29

## Contexto

Na Fase 2, o operador identifica a sala com a tag NFC colada na porta. O app também precisa gravar essas tags. A decisão tem 3 partes: como o Android entrega a tag, o que a tag guarda e onde fica a lógica do formato.

## Decisão

1. **Reader Mode (`NfcAdapter.enableReaderMode`), e não foreground dispatch.**
   - O Reader Mode entrega o objeto `Tag` num callback, sem `Intent` e sem `onNewIntent`.
   - Ele desliga a emulação de cartão (HCE) e o P2P: o celular só lê.
   - O Android liga e desliga o modo nos `onResume`/`onPause` da Activity.
   - O plugin passa a ser `ActivityAware`, porque o modo precisa da Activity.
   - O modo fica ligado só enquanto uma tela espera uma tag (leitura ou gravação pendente).
2. **Flags:** NFC-A, B, F e V. Sem `FLAG_READER_SKIP_NDEF_CHECK` (o Android lê o NDEF e o app usa o `cachedNdefMessage`, sem entrada e saída). Com o som do sistema. Presence check a cada 1 s.
3. **Conteúdo da tag:** um registro NDEF Text (RTD "T") com `sala:<código>`, em UTF-8, idioma `pt`. O código tem de 1 a 16 caracteres (letras, dígitos, `-` e `_`).
   - Texto, e não URI: um registro URI abre o navegador em qualquer celular.
   - Sem Android Application Record (AAR): a tag não abre o app sozinha, e gasta menos bytes.
   - Só o código, e não o nome da sala: o nome muda, o código fica.
4. **O Dart codifica e decodifica o payload do registro Text.** O Kotlin entrega o payload cru do primeiro registro Text e grava o payload que o Dart montou. O formato tem testes unitários no `_core`, sem aparelho.
5. **Gravação na "próxima tag":** o Dart pede a gravação, e o Kotlin grava a próxima tag que chega. A gravação pendente tem prioridade sobre a leitura. Um novo pedido ou `cancelarGravacao` termina o pedido anterior como `cancelada`.
6. **Erros da gravação viram um enum** (`ErroGravacaoMsg` → `FalhaGravacao`), e não exceções. `TagLostException` vira `tagPerdida`, as outras `IOException` viram `falhaDeComunicacao`. O texto técnico vai no campo `detalhe`, para o log.

## Consequências

- A tag da porta só funciona com a tela "Identificar sala" aberta. Fora dela, o Android trata a tag como sempre.
- O app não bloqueia as tags (`makeReadOnly`). Assim, uma sala pode mudar de código. Num sistema real, considere bloquear a tag ou usar a senha da NTAG21x.
- O UID não identifica a sala: algumas tags geram um UID aleatório. O UID aparece só para diagnóstico.
- A leitura e a gravação reais precisam de teste num celular com NFC. Os testes automáticos usam o `LeitorNfcFake`.
