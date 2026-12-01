# ADR 0006 — Deploy do painel web no GitHub Pages, por GitHub Actions

- **Status:** aceito
- **Data:** 2026-11-30

## Contexto

Na Fase 6, o painel em Flutter Web (Fase 5) sai da máquina e fica num endereço público. O plano listava 2 opções: o Firebase Hosting e o GitHub Pages. O painel ainda não tem backend nem login: ele mostra os dados de exemplo do próprio build (ADR 0005).

## Decisão

1. **GitHub Pages, publicado por um workflow do GitHub Actions** (`.github/workflows/deploy-painel.yaml`).
   - O repositório já é público e já tem o CI no Actions. O Pages não pede uma conta nova, um projeto nem um token guardado num secret.
   - O endereço é `https://marivaldojunior.github.io/inventario_rfid/`.
2. **Um workflow separado do CI.**
   - O deploy precisa de `pages: write` e `id-token: write`. O CI não precisa dessas permissões, e cada workflow recebe só o que usa.
   - O deploy só roda num push na `main` que muda o painel, o `_core` ou as dependências, ou pelo botão "Run workflow" (`workflow_dispatch`).
   - O job de build roda os testes do painel antes do build: só o que passou nos testes vai para o ar.
   - O `id-token` permite que o `deploy-pages` prove ao Pages, por OIDC, que o artefato veio deste workflow, sem uma chave guardada.
   - `concurrency: pages` com `cancel-in-progress: false`: um deploy que já começou termina, e o próximo espera. Cancelar no meio pode deixar o site com uma versão parcial.
3. **`--base-href /inventario_rfid/`.**
   - Uma página de projeto do GitHub Pages fica num subcaminho, e não na raiz do domínio. Sem o `base-href`, o navegador busca o `main.dart.js` em `/main.dart.js`, recebe um 404, e o painel abre em branco.
   - O workflow usa o nome do repositório do contexto (`github.event.repository.name`), e assim continua certo num fork ou depois de renomear o repositório.
   - Armadilha no Windows: no Git Bash, o MSYS converte o argumento `/inventario_rfid/` num caminho do Windows, e o `flutter build` recusa o valor. Use `MSYS_NO_PATHCONV=1` para testar na máquina. O CI roda no Linux e não tem o problema.
4. **A URL com `#` continua (ADR 0005).**
   - O GitHub Pages não devolve o `index.html` para um caminho desconhecido. Com a URL sem `#`, o link `/inventario_rfid/conferencias/<id>` daria 404 ao recarregar a página.
   - Com `#`, o servidor só vê `/inventario_rfid/`, e o `go_router` lê o resto. O link direto funciona sem nenhum truque no servidor.
5. **Teste local do subcaminho.** O build com o `base-href` foi servido em `/inventario_rfid/` por um servidor local, e o link direto para uma conferência abriu certo.

## Alternativas descartadas

- **Firebase Hosting.** Ele aceita reescrever qualquer caminho para o `index.html` (a URL sem `#` funcionaria) e tem canais de pré-visualização por pull request. Mas ele pede uma conta e um projeto no Firebase, e um token ou uma conta de serviço guardada como secret no GitHub. Para um painel de estudo sem backend, o custo de configuração não compensa. Ele volta a fazer sentido junto com um backend no Firebase.
- **O truque do `404.html`** (copiar o `index.html` como `404.html` para a URL sem `#`). O GitHub Pages responde a página com o status 404: os buscadores e algumas ferramentas tratam a página como erro. A URL com `#` não precisa disso.
- **Publicar pela branch `gh-pages`.** É o modo antigo: o build vai para uma branch, e o histórico do repositório cresce com os arquivos gerados a cada deploy. O deploy por artefato do Actions não versiona o build.
- **Um passo de deploy dentro do `ci.yaml`.** Daria as permissões do Pages a todo o CI, também nos pull requests.

## Consequências

- O primeiro deploy só funciona depois de o dono do repositório escolher a fonte "GitHub Actions" em Settings > Pages. Sem isso, o job `deploy` falha.
- O painel publicado mostra os dados de exemplo. Quando existir um backend, o build recebe `--dart-define=URL_DO_SERVIDOR=...`, e o servidor precisa liberar o CORS para `https://marivaldojunior.github.io`.
- O build pesa cerca de 47 MB, quase tudo do CanvasKit. O navegador baixa só uma parte na primeira visita e guarda em cache.
- O painel não tem login. Qualquer pessoa com o link vê os dados de exemplo. Com dados reais, o login vem antes do deploy.

## Referências

- GitHub Pages, publicar com um workflow personalizado: docs.github.com/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages
- `actions/deploy-pages`: github.com/actions/deploy-pages
- Flutter, deploy para a web: docs.flutter.dev/deployment/web
- Flutter, estratégias de URL: docs.flutter.dev/ui/navigation/url-strategies
