# Conferência de inventário com RFID e NFC

App 5 do plano de estudos de Flutter com visão computacional e IA. O operador lê a tag NFC da sala, depois lê os itens por RFID ou código de barras, e o app mostra os itens que faltam e os itens que sobram. Um painel em Flutter Web mostra as conferências.

**Fase atual:** Fase 1 — Domínio e simulador: sessão de conferência, leitor de tags em lotes e simulador RFID com leituras repetidas.

**Próximo passo:** Fase 2 — NFC: leitura da tag da sala e gravação de NDEF nas tags de localização.

Módulos do `scanner-vc-ia-rfid` estudados neste app: `nfc`, `rfid`, `barcode-hardware`.

## Arquitetura

```
inventario_rfid/
├── app/                                 # Flutter: UI, estado (Riverpod), adaptadores
├── painel_web/                         # Flutter Web: painel das conferências
├── packages/
│   ├── inventario_rfid_core/         # Dart puro: domínio, regras, interfaces, fakes
│   └── inventario_rfid_native/       # Plugin Android: Kotlin + ponte Pigeon
│       └── pigeons/plataforma_api.dart  # Contrato da ponte (fonte do código gerado)
├── docs/adr/                            # Decisões técnicas
└── pubspec.yaml                         # Pub workspace + scripts do Melos
```

| Dart (Flutter) | Kotlin (plugin) |
| --- | --- |
| Regra de conferência (esperado × lido) | NFC Reader Mode, leitura e gravação NDEF |
| Interface `LeitorDeTags` + simulador | `BroadcastReceiver` das Intents do DataWedge (RFID UHF e código de barras) |
| Persistência offline e sincronização | Agrupamento em lotes e remoção de EPCs duplicados |
| Painel em Flutter Web (`painel_web/`) | — |

## Requisitos

- Flutter 3.50 (Dart 3.14) ou mais novo.
- JDK 17 ou mais novo.
- Um aparelho Android físico.

## Como rodar

1. Instale as dependências na raiz do monorepo:

   ```powershell
   flutter pub get
   ```

2. Conecte o aparelho Android com a depuração USB ligada.

3. Rode o app no flavor dev:

   ```powershell
   cd app; flutter run --flavor dev
   ```

## Comandos

| Comando | O que faz |
| --- | --- |
| `dart run melos run analyze` | Análise estática em todos os pacotes. |
| `dart run melos run test` | Todos os testes. |
| `dart run melos run pigeon` | Gera de novo o código da ponte depois de mudar `pigeons/plataforma_api.dart`. |
| `flutter run --flavor prod --release` | Roda o flavor prod (rode dentro de `app/`). |
| `cd painel_web; flutter run -d chrome` | Roda o painel web no Chrome. |

## Flavors

| Flavor | Nome no aparelho | Diferenças |
| --- | --- | --- |
| `dev` | Inventário DEV | Faixa "DEV" e ferramentas de depuração. Flavor padrão. |
| `prod` | Inventário RFID | Sem ferramentas de depuração. |

O release ainda assina com a chave de debug. Configure uma chave de release antes de publicar.

## Roadmap

- [x] **Fase 0 — Estrutura:** monorepo, flavors, CI e ponte mínima com o Kotlin.
- [x] **Fase 1 — Domínio e simulador:** regra de conferência no `_core` e um simulador que gera leituras de tag.
- [ ] **Fase 2 — NFC:** leitura da tag da sala e gravação de NDEF nas tags de localização.
- [ ] **Fase 3 — Leitura em massa:** Intents do DataWedge, `EventChannel` em lotes e remoção de duplicados.
- [ ] **Fase 4 — Offline:** conferências salvas no Drift e fila de sincronização.
- [ ] **Fase 5 — Painel web:** lista de conferências, filtros e detalhe por sala, com o `_core` compartilhado.
- [ ] **Fase 6 — Deploy:** Flutter Web no Firebase Hosting ou no GitHub Pages.

## Cuidados

- O NFC funciona num celular Android comum.
- O RFID UHF precisa de um coletor Zebra com DataWedge. Use o simulador se você não tiver o coletor.
