## 0.5.0

- Fase 4 — Offline: `RegistroDeConferencia` e `LeituraRegistrada` (uma linha por código, com a origem e a hora da primeira leitura), `SessaoDeConferencia.retomada` e `leituras`. Formato JSON versionado (`versaoDoFormato`, `codificarConferencia`, `decodificarConferencia`), lido também pelo painel web. Fila de envio com regras puras (`ItemDaFila`, `EstadoDoEnvio`, `PoliticaDeReenvio` com backoff exponencial, full jitter e limite de tentativas), chave de idempotência (`gerarUuidV4`), `Sincronizador`, interfaces `RepositorioDeConferencias` e `ServidorDeConferencias` e os fakes (`RepositorioDeConferenciasEmMemoria`, `ServidorDeConferenciasFake` com latência, falhas, timeouts e respostas perdidas).

## 0.4.0

- Fase 3 — Leitura em massa: `IntentDataWedge`, `interpretarDataWedge` e `interpretarLoteDataWedge` (origem, vários EPCs por Intent, `decode_data` como reserva) e `normalizarEpc` (hex maiúsculo, sem espaços). A `SessaoDeConferencia` continua a ser a única regra de duplicados. Teste de carga com 5.000 leituras.

## 0.3.0

- Fase 2 — NFC: `Resultado` (`Sucesso`/`Falha`), codificação e decodificação do registro NDEF Text (UTF-8 e UTF-16), formato `sala:<código>` (`TagDaSala`, `identificarSala`), `TagNfcLida`, `FalhaGravacao` e `LeitorNfc` com stream de tags e gravação. O `LeitorNfcFake` simula tags com `aproximar`.

## 0.2.0

- Fase 1 — Domínio e simulador: sessão de conferência, leitor de tags em lotes e simulador RFID com leituras repetidas.

## 0.1.0

- Fase 0: estrutura inicial.
