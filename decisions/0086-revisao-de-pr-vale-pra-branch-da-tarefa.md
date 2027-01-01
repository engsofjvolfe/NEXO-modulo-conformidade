# 0086 — A revisão de PR vale pra branch da tarefa

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0086 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* a revisão de PR passa a ser registrada com a branch da
tarefa revisada, e abrir o PR exige uma revisão daquela branch, feita
depois da última edição. A revisão de outra tarefa, aberta em paralelo
noutra pasta, deixa de valer.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-31-revisao-de-pr-valia-de-qualquer-tarefa>):
`pr-review-log.txt` é um diário único do projeto, e a seção 3c olhava só
a última linha dele -- uma revisão de qualquer tarefa liberava o PR de
outra.

Alternativas reais:

- **Prender a revisão à sessão** -- descartada: quem registra é a
  consulta do módulo, rodada pela revisão de PR, que não recebe dado da
  sessão.
- **Prender a revisão ao conteúdo revisado** (uma soma de tudo o que a
  tarefa mexeu) -- descartada: a última edição da sessão
  depois da revisão já invalida, e a soma pediria um retrato de arquivos
  fora de commit a cada PR.
- **Prender a revisão à branch da pasta onde ela roda** -- escolhida: a
  branch de uma tarefa só fica numa pasta de trabalho por vez.

## Decisão

- `scripts/consulta.sh registrar-revisao` grava
  `<data> revisao-de-pr executada branch=<branch da pasta atual>`;
  fora de uma branch, recusa.
- `antes-da-acao.sh`, seção 3c (`pr-exige-revisao: sim`): vale a última
  linha com a branch da pasta onde o PR é aberto, depois da última
  edição da sessão.

## Consequências

- Linha antiga do diário, sem branch, não vale: a primeira abertura de
  PR depois da troca pede a revisão de novo.
- Testado num projeto de teste descartável, com uma ferramenta inventada:
  942 casos, com o esperado calculado pela construção de cada caso
  (comandos, caminhos, nomes de arquivo, respostas do juiz e ações que
  mudam regra, branch ou commit por formas que o texto não mostra -- numa
  ação que falha, em segundo plano --, gerados por combinação) e casos de
  controle, todos certos; a versão anterior falha em 463 -- 462 nos casos
  dos itens e um de controle, um bloqueio falso dela (`git branch -f
  <outra>` rodado na branch protegida). 600 ações comuns sorteadas, em duas
  sequências, com os vigias do git ligados (348 passaram, 252 barradas),
  deram o mesmo resultado da versão anterior. 50 versões do código
  quebradas de propósito, todas pegas.
- Confirmação ao vivo numa sessão real pendente -- ver
  [tasks.md](../docs/tasks.md).
