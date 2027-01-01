# 0088 — Assistentes listam arquivos também pelo git

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0088 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* os assistentes do módulo que listam arquivos passam a poder
listar também por `git ls-files`, um comando só de leitura que existe em
todo projeto com git -- pra ferramenta que não tem uma ação própria de
listar arquivos.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-31-assistentes-sem-como-listar-arquivos-sem-a-acao-de-listar>):
a lista `pode:` dos assistentes só tinha `listar`, a ação de listar da
ferramenta. Ferramenta que lista pelo terminal
([pitfalls.md](<../docs/pitfalls.md#2026-12-31-ferramenta-sem-acao-propria-de-listar-arquivos>))
deixava o assistente sem como listar: todo comando de terminal fora da
lista é barrado
([decisions/0072](<0072-assistente-do-modulo-so-faz-o-que-declara.md>)).

Alternativas reais:

- **`find` ou `ls` na lista** -- descartada: as opções deles escrevem,
  apagam ou rodam programa (`-delete`, `-exec`), e a forma da lista não
  separa opção boa de ruim.
- **Consulta nova do módulo que lista arquivos** -- descartada: repete o
  que o git já faz.
- **`git ls-files` e `git ls-files <valor>`** -- escolhida: só lê, sem
  opção na forma.

## Decisão

- `fiscal-das-instrucoes`, `revisor-referencias-cruzadas`,
  `revisor-testes`, `revisor-valores-fixos` e
  `revisor-visao-de-conjunto` (os que têm `listar`) ganham `rodar git
  ls-files` e `rodar git ls-files <valor>`.

## Consequências

- `git ls-files` lista o que está no controle de versão; arquivo novo da
  tarefa, ainda fora dele, vem de `consulta.sh arquivos-da-tarefa`.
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
