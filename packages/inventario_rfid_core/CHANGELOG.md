## 0.4.0

- Fase 3 — Leitura em massa: `IntentDataWedge`, `interpretarDataWedge` e `interpretarLoteDataWedge` (origem, vários EPCs por Intent, `decode_data` como reserva) e `normalizarEpc` (hex maiúsculo, sem espaços). A `SessaoDeConferencia` continua a ser a única regra de duplicados. Teste de carga com 5.000 leituras.

## 0.3.0

- Fase 2 — NFC: `Resultado` (`Sucesso`/`Falha`), codificação e decodificação do registro NDEF Text (UTF-8 e UTF-16), formato `sala:<código>` (`TagDaSala`, `identificarSala`), `TagNfcLida`, `FalhaGravacao` e `LeitorNfc` com stream de tags e gravação. O `LeitorNfcFake` simula tags com `aproximar`.

## 0.2.0

- Fase 1 — Domínio e simulador: sessão de conferência, leitor de tags em lotes e simulador RFID com leituras repetidas.

## 0.1.0

- Fase 0: estrutura inicial.
