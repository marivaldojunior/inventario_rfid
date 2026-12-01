# inventario_rfid_web

Painel em Flutter Web do App 5, publicado em https://marivaldojunior.github.io/inventario_rfid/. Veja o [README do monorepo](../README.md), o [ADR 0005](../docs/adr/0005-painel-web-fonte-rotas-e-layout.md) e o [ADR 0006](../docs/adr/0006-deploy-do-painel-no-github-pages.md) (deploy).

## Como rodar

Com os dados de exemplo (`assets/conferencias_exemplo.json`):

```powershell
flutter run -d chrome
```

Com um servidor que responde `GET /conferencias`:

```powershell
flutter run -d chrome --dart-define=URL_DO_SERVIDOR=https://exemplo.com/api
```

## O que o painel mostra

- A lista de conferências, com busca, estado, situação, sala e período.
- O detalhe da conferência: encontrados, faltando, sobrando, a tabela das leituras e as outras conferências da sala.
- Os registros ignorados: um formato mais novo ou um campo inválido não derruba a lista.
- Com 840 px ou mais, a lista e o detalhe ficam lado a lado. Abaixo disso, um de cada vez.
- O link `#/conferencias/<id>` abre o painel direto na conferência.
