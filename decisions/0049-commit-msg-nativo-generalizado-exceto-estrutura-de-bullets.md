# ADR 0049 — commit-msg nativo generalizado, exceto estrutura de bullets

*Em resumo:* `scripts/hooks/commit-msg` (runtime git nativo, POSIX, sem
`jq` garantido) passa a ler a mesma declaração de peça 5 (`padrao:`)
que `pre_commit_hygiene.sh` lê do lado Claude Code, com parser próprio
-- cobre trailer proibido, prefixo de título (`docs:`/`fix:`) e caminho
de arquivo antes de dois-pontos no título, as três regras auditadas
linha por linha nesta rodada. Detecção de commit de merge e exigência
de bullet no corpo ficam hardcoded, sem mudança de comportamento -- a
primeira é formato universal do próprio git, a segunda é regra de
forma estrutural com um único consumidor.

## Status

Substituído pelo [ADR-0076](<0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

## Contexto

Auditoria completa de `scripts/hooks/commit-msg` (arquivo lido por
inteiro nesta rodada) revelou cinco regras distintas: trailer
proibido, prefixo de título proibido, caminho de arquivo proibido
antes de dois-pontos, isenção de commit de merge, e corpo obrigatório
em bullets (com isenção pro bloco final "Testado..."). As três
primeiras resolvem a mesma pergunta que peça 5 já resolve (um padrão
aparece ou não num recorte de texto) -- cada uma, hoje, com a própria
regex fixa, sem nenhuma relação declarada com o que
`pre_commit_hygiene.sh` já lê do lado Claude Code pra, em teoria, a
mesma mensagem de commit.

Alternativas reais consideradas:

- **Dar `source` em `lib/common.sh`/`lib/convencao.sh` a partir de
  `commit-msg`** -- descartada: os dois arquivos dependem de `jq`, e
  este hook roda pro git em si, pra qualquer ferramenta, sem garantia
  de `jq` disponível no ambiente de quem commita.
- **Parser próprio, em bash puro** (shebang `#!/bin/bash`, já usado no
  arquivo original, com sintaxe `[[ ]]` -- "sem jq" não significa "sem
  bash"), lendo a MESMA declaração (`padrao:` dentro do bloco marcado)
  com extrator de campo duplicado de propósito -- escolhida: duplicação
  de runtime aceita (dois parsers, um ambiente sem `jq`), a declaração
  em si nunca duplica.
- **Generalizar também merge/bullets como gramática de peça 5** --
  descartada: a primeira é universal do git, não convenção de projeto;
  a segunda é máquina de estados linha a linha com exceção de sufixo,
  categoricamente diferente de "um padrão aparece ou não", com um único
  consumidor -- sem ganho em virar gramática genérica.

## Decisão

`scripts/hooks/commit-msg` ganha `instrucoes_arquivo` (lê
`.claude/instrucoes-caminho` direto, sem `source`, mesma convenção de
peça 1 -- ver decisions/0039), `padroes_bloco` (awk puro extraindo
`<!-- conformidade-padroes-inicio/-fim -->`), `campo_valor` (mesmo
extrator de `convencao_campo`, duplicado) e `superficie_contem` (mesmo
teste de `padrao_ids_por_superficie`, duplicado). `checar_padroes_proibidos`
roda duas vezes: `superficie=commit-mensagem` (texto inteiro) e
`superficie=commit-titulo` (primeira linha -- subsuperfície que só
existe neste runtime nativo, já que `pre_commit_hygiene.sh` cobre o
conteúdo equivalente via `commit-mensagem`, texto inteiro do comando
`-m`/heredoc). Detecção de merge (`^Merge (branch|pull request)`) e
exigência de bullet no corpo seguem hardcoded, sem mudança de
comportamento.

## Consequências

- `bash -n` sem erro em `scripts/hooks/commit-msg`.
- Projeto hospedeiro sem `padrao:` declarado com
  `superficie=commit-mensagem`/`commit-titulo`: as três regras antigas
  (trailer, prefixo, caminho) deixam de ser exigidas por este script --
  precisam ser redeclaradas.
- Risco aceito, não eliminado: os dois parsers (`lib/convencao.sh`,
  bash+`jq`; `commit-msg`, POSIX/bash puro) podem divergir sutilmente ao
  longo do tempo se só um for atualizado -- mitigação sugerida (teste
  de conformidade cruzada entre os dois), não implementada nesta
  rodada, ver `tasks.md`.
- Teste ao vivo contra um commit real, fora da própria sessão que
  escreveu esta correção, ainda pendente -- ver `tasks.md`.

## Nota de acompanhamento, 21-12-2026

*Em resumo:* a forma do corpo do commit (lista de itens, com fecho aceito) deixa de ser fixa no gancho nativo e passa a ser declarada pelo projeto (`superficie=commit-corpo-linha`, campo `ate=`). Só a detecção de commit de mesclagem continua fixa, por ser formato do próprio git.

*Em detalhe técnico:* ver [decisions/0061](<0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>).
