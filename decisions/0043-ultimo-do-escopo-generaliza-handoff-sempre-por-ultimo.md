# ADR 0043 — Último-do-escopo generaliza "handoff sempre por último"

*Em resumo:* `ultimo-do-escopo=sim` (peça 2, campo do artefato)
generaliza "handoff.md é sempre a última coisa tocada" (item 6 de
`pre_edit_safety.sh`, item 8 de `pre_commit_hygiene.sh`) pra qualquer
artefato que um projeto queira marcar como o fecho de um escopo. Duas
funções, uma por momento (tempo de edição, tempo de commit) -- ambas
resolvem (id, escopo) pela mesma primitiva (`artefato_casar_caminho`),
única resolução que a tarefa proibiu duplicar.

## Status

Aceito.

## Contexto

A regra "handoff.md por último" estava hardcoded a esse nome de
arquivo em dois pontos distintos (checagem em tempo real, na própria
edição; checagem retrospectiva, no commit, via `EDIT_LOG`) -- os dois
pontos continuam fazendo sentido separados (checam fatos diferentes:
estado agora x ordem completa da sessão em stage), mas o nome fixo do
arquivo bloqueava qualquer projeto que quisesse aplicar a mesma regra a
outro artefato, ou não tivesse nenhum arquivo chamado exatamente
`handoff.md`.

Alternativas reais consideradas:

- **Nome de arquivo configurável por constante única** -- descartada:
  continua sendo um arquivo fixo por projeto inteiro, não por escopo
  (um projeto com mais de um módulo quer "o handoff de cada módulo por
  último", não um arquivo global).
- **Campo `ultimo-do-escopo=sim` no artefato, resolvido por escopo via
  `artefato_casar_caminho`** -- escolhida: qualquer artefato, em
  qualquer escopo, pode ser marcado; a checagem usa sempre a mesma
  resolução de (id, escopo) que o resto da peça 2 já usa.

## Decisão

`lib/convencao.sh` ganha `artefato_ultimo_do_escopo(id)` (bool, lê o
campo) e duas funções de violação: `artefato_ultimo_do_escopo_violado(caminho_rel)`
(tempo de edição -- casa o caminho, varre os outros ids do bloco,
sinaliza o primeiro id marcado já tocado no mesmo escopo) e
`artefato_ultimo_violacoes_em_log(caminho_log)` (tempo de commit -- lê
o `EDIT_LOG` linha a linha, já cronológico por ser log de append,
sinaliza qualquer entrada do mesmo escopo posterior à primeira entrada
de um id marcado). `pre_edit_safety.sh` item 6 chama a primeira,
generalizando também a releitura do próprio artefato marcado
(reaproveita `synthesis_fresh_bytes`, já genérica, em vez de hardcoded
a `/docs/handoff.md`). `pre_commit_hygiene.sh` item 8 chama a segunda,
contra `EDIT_LOG`.

## Consequências

- `bash -n` sem erro em `lib/convencao.sh`, `pre_edit_safety.sh`,
  `pre_commit_hygiene.sh`.
- `post_edit_track.sh` passa a gravar caminho relativo (não mais
  absoluto) no `EDIT_LOG` -- correção necessária pra
  `artefato_ultimo_violacoes_em_log` resolver cada entrada via
  `artefato_casar_caminho` (templates nunca têm barra inicial); outros
  leitores do mesmo log (`statusline.sh`, `pre_pr_review_check.sh`)
  usam só basename ou o campo de timestamp, comportamento preservado.
- Projeto hospedeiro sem nenhum `ultimo-do-escopo=sim` declarado: as
  duas funções nunca sinalizam nada.
- Teste ao vivo, numa sessão nova, ainda pendente -- ver `tasks.md`.
