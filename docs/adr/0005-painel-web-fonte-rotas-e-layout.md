# ADR 0005 — Painel web: fonte de dados, leitura tolerante, rotas e layout adaptativo

- **Status:** aceito
- **Data:** 2026-11-30

## Contexto

Na Fase 5, o painel em Flutter Web mostra as conferências que os coletores enviam: uma lista com filtros, o detalhe de cada conferência e o histórico por sala. O painel compartilha o `_core` com o app mobile. Ainda não existe um backend (ADR 0004). O deploy é a Fase 6.

A decisão tem 5 partes: de onde vêm os dados, como o painel lê o JSON, onde ficam os filtros, como as rotas funcionam e como o layout se adapta à tela.

## Decisão

1. **Fonte de dados atrás de uma interface (`FonteDeConferencias`).**
   - `FonteDeExemplo` lê `assets/conferencias_exemplo.json`, um arquivo no formato 1, o mesmo JSON que o app envia no `POST`.
   - `FonteHttp` lê `GET <URL_DO_SERVIDOR>/conferencias`, uma lista JSON no mesmo formato. A URL vem do `--dart-define=URL_DO_SERVIDOR`. Sem ela, o painel usa os dados de exemplo.
   - O `--dart-define` vai para o JavaScript gerado. Ele serve para uma URL, mas nunca para um segredo.
   - O `FonteHttp` decodifica os bytes em UTF-8. O `Response.body` usa Latin-1 quando o servidor não manda o `charset`, e "reuniões" viria errado.
2. **Leitura tolerante por registro.**
   - O painel lê cada item com o `decodificarConferencia` do `_core`, a mesma função do app.
   - Um registro com um formato mais novo (`VersaoNaoSuportada`) ou com um campo inválido (`CampoInvalido`) não derruba a lista. Ele vai para a lista de ignorados, e o painel mostra quantos foram ignorados e por quê.
   - Motivo: um aparelho com uma versão nova do app pode enviar o formato 2 antes de o painel ser atualizado. Uma lista vazia por causa de 1 aparelho esconderia todas as outras conferências.
   - Só uma falha da fonte inteira (rede, HTTP diferente de 200, texto que não é uma lista JSON) mostra a tela de erro.
   - O painel recalcula os números com o `resultado` do `_core` e ignora o bloco `resumo` do JSON. O painel e o app nunca mostram números diferentes.
3. **Filtros em Dart puro, no painel.**
   - `FiltroDeConferencias` tem a busca, o estado, a situação (com ou sem divergência), a sala e o período. Os testes não precisam de uma tela.
   - O filtro fica no painel, e não no `_core`, porque só o painel filtra assim.
   - A busca ignora maiúsculas e acentos.
   - O período compara a **data local** do início. O JSON traz UTC: a conferência das 22h de 10/03 em Brasília é 01h de 11/03 em UTC.
   - O estado dos filtros fica num `Notifier` do Riverpod, como no app.
4. **Rotas com `go_router`, URL com `#`.**
   - `/` mostra a lista. `/conferencias/:id` mostra a lista com a conferência selecionada. A URL é o estado da seleção: um link abre o painel direto na conferência.
   - O painel usa a estratégia padrão do Flutter Web, com `#` (`/#/conferencias/<id>`). A URL sem `#` (`usePathUrlStrategy`) exige que o servidor devolva o `index.html` para qualquer caminho. O GitHub Pages não faz isso sozinho. A Fase 6 decide de novo.
   - As rotas não têm animação (`NoTransitionPage`), porque a lista e o detalhe são a mesma página (item 5).
   - A seta de voltar usa `go('/')`, e não `pop`: quem abriu um link direto no detalhe não tem uma página anterior.
   - Um id desconhecido mostra um aviso com o botão "Ver todas as conferências". Um caminho desconhecido mostra a lista.
5. **Uma página, 2 layouts.**
   - Com 840 px ou mais (a classe "expanded" das window size classes do Material 3), a lista (440 px) e o detalhe ficam lado a lado.
   - Abaixo de 840 px, a lista e o detalhe ocupam a tela inteira, um de cada vez.
   - A rota só diz qual conferência está selecionada. Quando a janela do navegador muda de tamanho, a tela troca de layout e mantém a seleção.
   - Os filtros ficam num `Wrap`, e a tabela das leituras rola na horizontal. Um layout só serve do celular ao monitor largo.

## Alternativas descartadas

- **Um servidor falso dentro do painel, como no app.** O painel só lê. Um arquivo JSON no formato real testa o caminho de leitura com dados de verdade e não precisa de código extra.
- **Recusar a lista inteira quando 1 registro falha.** É mais simples, mas o painel ficaria vazio por causa de um aparelho.
- **Filtros no `_core`.** O app mobile não usa estes filtros. Eles aumentariam o `_core` sem uso.
- **2 rotas com telas diferentes para a lista e o detalhe.** No layout de 2 painéis, a lista seria construída de novo a cada clique, e a rolagem e os filtros se perderiam.
- **`NavigationRail` ou `adaptive_scaffold`.** O painel tem uma seção só. Um menu lateral não teria itens.

## Consequências

- O painel roda hoje sem backend. Quando o servidor existir, o build usa `--dart-define=URL_DO_SERVIDOR=https://...`.
- O servidor precisa mandar o cabeçalho CORS (`Access-Control-Allow-Origin`) com a origem do painel. Sem ele, o navegador bloqueia a resposta, e o erro real só aparece no console do navegador.
- O endpoint `GET /conferencias` devolve a lista inteira. Com muitas conferências, ele vai precisar de paginação e de filtros no servidor. A lista do painel já é preguiçosa (`SliverList.builder`).
- O painel não tem login. Qualquer pessoa com o link vê as conferências. O login entra junto com o backend.
- As datas aparecem no fuso do navegador, que pode ser diferente do fuso do aparelho que conferiu.

## Referências

- Material 3, window size classes: m3.material.io/foundations/layout/applying-layout/window-size-classes
- Flutter, URL strategies on the web: docs.flutter.dev/ui/navigation/url-strategies
- `go_router`: pub.dev/packages/go_router
- RFC 8259 (JSON em UTF-8), seção 8.1
