# 0085 — O gancho de remover pasta de tarefa remove a worktree

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0085 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o gancho que a ferramenta chama pra remover uma pasta de
tarefa passa a remover a pasta de verdade, como o gancho de criar a
cria. Pasta com trabalho fora de commit fica, e a remoção falha dizendo
por quê: quem decide o que fazer com esse trabalho é a pessoa.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-31-remover-pasta-de-tarefa-nao-removia>):
`remover-pasta-de-tarefa.sh` só rodava o "antes de remover" do projeto,
contando que a ferramenta removesse depois. Ferramenta que deixa a
criação com o gancho de criar pode deixar também a remoção com o gancho
de remover
([pitfalls.md](<../docs/pitfalls.md#2026-12-31-remocao-de-pasta-de-tarefa-por-gancho-fica-com-o-gancho>)):
a pasta, o registro dela no git e a branch ficavam.

Alternativas reais:

- **Remover forçando** (`git worktree remove --force`) -- descartada:
  apaga mudança fora de commit e arquivo novo.
- **Remover também a branch** -- descartada: ela pode ter commit que não
  foi pra lugar nenhum.
- **Remover pelo git, sem forçar, e manter a branch** -- escolhida.

## Decisão

- `ganchos/remover-pasta-de-tarefa.sh`: pasta que não existe, nada a
  fazer; a pasta principal do projeto, recusa; senão roda o
  `worktree: antes-de-remover` declarado (peça 10) e
  `git worktree remove` sem forçar. Falhou (mudança fora de commit,
  arquivo novo, pasta trancada, pasta que não é worktree do projeto):
  código 1, com o motivo do git. Removida: linha em
  `worktree-cleanup.log`.

## Consequências

- Ferramenta que remove a pasta por conta própria depois do gancho
  encontra a pasta já removida.
- Arquivo ignorado pelo `.gitignore` dentro da pasta sai junto -- o
  critério é o do próprio git.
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
