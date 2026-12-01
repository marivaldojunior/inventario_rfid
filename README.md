# Conferência de inventário com RFID e NFC

App 5 do plano de estudos de Flutter com visão computacional e IA. O operador lê a tag NFC da sala, depois lê os itens por RFID ou código de barras, e o app mostra os itens que faltam e os itens que sobram. Um painel em Flutter Web mostra as conferências.

**Fase atual:** Fase 6 — Deploy: um workflow do GitHub Actions testa e publica o painel web no GitHub Pages, em https://marivaldojunior.github.io/inventario_rfid/ (ADR 0006). O painel lista as conferências com filtros e detalhe por sala, com o `_core` compartilhado (ADR 0005). No app, as conferências ficam offline no Drift, com uma fila de envio idempotente (ADR 0004).

**Próximo passo:** todas as fases do roadmap estão prontas. Falta um backend real para a fila de envio e o painel, e o teste no aparelho (NFC e DataWedge).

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

## NFC (Fase 2)

A tag da porta tem um registro NDEF Text com `sala:<código>`, por exemplo `sala:101`. As decisões estão no [ADR 0002](docs/adr/0002-nfc-reader-mode-e-ndef-texto.md).

1. Abra "Gravar tag da sala", escolha a sala e toque em "Gravar na tag".
2. Aproxime uma tag NTAG213, NTAG215 ou NTAG216 e segure o celular parado até a mensagem "Tag gravada".
3. Cole a tag na porta da sala.
4. Na conferência, abra "Identificar sala pela tag" e aproxime o celular da tag. O app abre a conferência da sala.

| Camada | O que faz |
| --- | --- |
| Kotlin (`ControladorNfc`) | Reader Mode, UID, payload do primeiro registro Text, gravação com `Ndef` ou `NdefFormatable`. |
| `_core` | Codifica e decodifica o registro Text, valida `sala:<código>`, interface `LeitorNfc` e `LeitorNfcFake`. |
| `app` | Telas "Identificar sala" e "Gravar tag da sala", com a leitura ligada só enquanto a tela está aberta. |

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

## Leitura pela câmera

A câmera é mais uma fonte da conferência, ao lado do simulador RFID e do coletor Zebra com DataWedge.

| Recurso | Como funciona |
| --- | --- |
| Itens pela câmera | `LeitorDeTagsDaCamera` implementa o `LeitorDeTags` do `_core`. Cada código de barras ou QR Code que aparece vira uma `LeituraDeTag` com origem `codigoDeBarras`. |
| Sala pelo QR Code | O QR Code da porta usa o mesmo conteúdo da tag NFC (`sala:101`) e o mesmo `TagDaSala.ler`. |
| Fonte das leituras | Seletor na tela inicial: Simulador, Câmera ou Zebra (DataWedge). Num aparelho sem o DataWedge, o app mostra uma mensagem e não abre a conferência. |
| Permissão | O app pede a permissão de câmera antes de abrir uma tela com preview. |

- A conferência, a sessão e a tela não mudaram: só a fábrica do leitor escolhe a fonte. Este é o ganho da interface `LeitorDeTags` criada na Fase 1.
- O Kotlin envia cada código uma vez por aparição (`DetectorDeAparicao`), e a `SessaoDeConferencia` conta cada código uma vez.

## Painel web (Fase 5)

| Recurso | Como funciona |
| --- | --- |
| Fonte | `FonteDeExemplo` lê `painel_web/assets/conferencias_exemplo.json`. Com `--dart-define=URL_DO_SERVIDOR`, a `FonteHttp` lê `GET <url>/conferencias`. |
| Leitura | Cada registro passa pelo `decodificarConferencia` do `_core`. Um formato mais novo ou um campo inválido vai para a lista de ignorados e não derruba a lista. |
| Filtros | Busca sem acento, estado, com ou sem divergência, sala e período (pela data local). |
| Rotas | `go_router` com `#`: o link `#/conferencias/<id>` abre a conferência. |
| Layout | Lista e detalhe lado a lado a partir de 840 px; um de cada vez no celular. |

Veja as decisões no [ADR 0005](docs/adr/0005-painel-web-fonte-rotas-e-layout.md) e como rodar no [README do painel](painel_web/README.md).

## Deploy do painel (Fase 6)

O workflow `deploy-painel.yaml` roda num push na `main` que muda o painel, o `_core` ou as dependências, e também pelo botão "Run workflow" da aba Actions.

1. Roda os testes do painel.
2. Gera o build com `--base-href /inventario_rfid/`.
3. Publica o artefato no GitHub Pages.

- A URL com `#` faz o link direto funcionar no GitHub Pages, sem reescrever caminhos no servidor.
- Para testar o subcaminho no Windows (Git Bash), use `MSYS_NO_PATHCONV=1 flutter build web --base-href /inventario_rfid/`.
- O painel publicado mostra os dados de exemplo, até existir um backend.

Veja as decisões no [ADR 0006](docs/adr/0006-deploy-do-painel-no-github-pages.md).

## Roadmap

- [x] **Fase 0 — Estrutura:** monorepo, flavors, CI e ponte mínima com o Kotlin.
- [x] **Fase 1 — Domínio e simulador:** regra de conferência no `_core` e um simulador que gera leituras de tag.
- [x] **Fase 2 — NFC:** leitura da tag da sala e gravação de NDEF nas tags de localização.
- [x] **Fase 3 — Leitura em massa:** Intents do DataWedge, `EventChannel` em lotes e remoção de duplicados.
- [x] **Fase 4 — Offline:** conferências salvas no Drift e fila de sincronização.
- [x] **Fase 5 — Painel web:** lista de conferências, filtros e detalhe por sala, com o `_core` compartilhado.
- [x] **Fase 6 — Deploy:** Flutter Web no Firebase Hosting ou no GitHub Pages.

## Cuidados

- O NFC funciona num celular Android comum. A tela "Identificar sala" precisa estar aberta para ler a tag.
- Algumas tags geram um UID aleatório. O app identifica a sala pelo texto da tag, não pelo UID.
- O RFID UHF precisa de um coletor Zebra com DataWedge. Use o simulador se você não tiver o coletor.
