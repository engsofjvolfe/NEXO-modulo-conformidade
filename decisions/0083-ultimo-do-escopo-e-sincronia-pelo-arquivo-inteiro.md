# 0083 — Último do escopo e sincronia conferidos pelo arquivo inteiro

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0083 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* editar de novo o documento que fecha um escopo deixa de
travar o commit, como já não travava a edição. E a regra de sincronia
passa a comparar o estado do arquivo inteiro antes e depois da edição,
não só o trecho trocado: tirar um item de uma lista que continua com
itens não muda o estado.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-31-ultimo-do-escopo-contava-a-si-mesmo-no-commit>)
e
[findings.md](<../docs/findings.md#2026-12-31-sincronia-comparava-so-o-trecho-editado>):
a conferência do commit (`artefato_ultimo_violacoes_em_log`) contava a
segunda edição do próprio último como edição depois dele; e a sincronia
de uma edição comparava o trecho antigo com o novo, que podem mudar de
estado sem o arquivo mudar.

Alternativas reais pra sincronia:

- **Trocar só a primeira ocorrência do trecho** -- descartada: a
  ferramenta pode trocar todas, e aí o estado calculado seria outro.
- **Trocar toda ocorrência do trecho no arquivo de agora** -- escolhida:
  com trecho que aparece uma vez, é o mesmo resultado; com trecho
  repetido, é o que a troca de todas faz.
- **Ler o arquivo depois da edição** (`depois-da-acao.sh`) --
  descartada: a edição já aconteceu, e esta trava é de antes.

## Decisão

- `artefato_ultimo_violacoes_em_log` (`lib/convencao.sh`, peça 4): só
  entrada de outro artefato, depois do último, é violação.
- `antes-da-acao.sh`, seção 2, sincronia na edição: o estado antigo é o
  arquivo de agora; o novo, o arquivo com toda ocorrência do trecho
  antigo trocada pelo novo. Sem o arquivo, ou sem o trecho nele, os dois
  trechos, como antes.

## Consequências

- Ferramenta que troca só a primeira de várias ocorrências pode ter a
  sincronia pedida a mais (estado calculado diferente do real); nunca a
  menos quando o trecho aparece uma vez.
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
