## 0.3.0

- Fase 3 — DataWedge: `BroadcastReceiver` exportado e ligado ao ciclo de vida da Activity, perfil criado pela DataWedge API (`SET_CONFIG`), gatilho do RFID por software, lotes por janela de 150 ms (`AgrupadorPorJanela`) no stream `lotesDataWedge` e detecção do pacote `com.symbol.datawedge` com `<queries>`.

## 0.2.0

- Fase 2 — NFC: Reader Mode (`ActivityAware`), stream de tags lidas (UID, tecnologias e payload do primeiro registro NDEF Text) e gravação de um registro NDEF Text na próxima tag (`Ndef` ou `NdefFormatable`).

## 0.1.0

- Fase 0: ponte mínima com Pigeon.
