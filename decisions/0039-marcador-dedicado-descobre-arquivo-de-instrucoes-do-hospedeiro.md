# ADR 0039 — Marcador dedicado descobre o arquivo de instruções do hospedeiro

*Em resumo:* `.claude/instrucoes-caminho` (uma linha, caminho relativo
à raiz do projeto hospedeiro) substitui a adivinhação de nome de
arquivo (`CLAUDE.md` na raiz ou dentro de `.claude/`) usada até aqui
pra achar o arquivo de instruções do projeto hospedeiro -- mesmo
padrão de marcador já usado por
[decisions/0036](<0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>)
(`.claude/conformidade-caminho`, que aponta pra onde este módulo foi
copiado -- arquivo diferente, mesmo princípio). Corrige, de quebra, um
bug confirmado por leitura em `pre_commit_hygiene.sh` item 9: o
pathspec do `git diff` ali era fixo em `.claude/CLAUDE.md`, nunca
batendo com um projeto que mantém o arquivo de instruções em outro
caminho.

## Status

Aceito.

## Contexto

`mandatory_reading_claude_md_path()` (`lib/common.sh`) tentava
adivinhar o nome e a pasta do arquivo de instruções do projeto
hospedeiro, entre um pequeno conjunto de candidatos fixos. Qualquer
projeto hospedeiro que usasse outro nome ou outra pasta ficava sem
suporte -- sem nenhum sinal de que a adivinhação tinha falhado, o
mecanismo de leitura obrigatória simplesmente não exigia nada.
Separadamente, `pre_commit_hygiene.sh` item 9 (deriva entre arquivo de
instruções e gancho que o aplica) comparava o commit contra o literal
`.claude/CLAUDE.md` -- bug confirmado por leitura: só disparava se o
arquivo estivesse exatamente nesse caminho, nunca para um projeto com
`CLAUDE.md` na raiz (layout mais comum).

Alternativas reais consideradas:

- **Ampliar a lista de nomes/pastas candidatos** -- descartada:
  adivinhação nunca cobre todo layout possível, e continua sem avisar
  quando falha; o projeto hospedeiro fica sem controle sobre onde o
  próprio arquivo mora.
- **Marcador dedicado, só com o caminho, lido uma vez por chamada de
  função** -- escolhida: mesmo princípio já em uso
  (decisions/0036), sem adivinhação, sem fallback -- marcador ausente
  significa, de propósito, "nenhum mecanismo que dependa disto aciona
  nada", nunca um bloqueio silencioso por engano de nome.

## Decisão

`lib/convencao.sh` ganha `instructions_file_path()` (lê
`.claude/instrucoes-caminho`, resolve via `resolve_path_string` já
existente, devolve caminho absoluto só se marcador e arquivo
existirem) e `instructions_file_relpath()` (string relativa crua, pra
pathspec de `git diff`/mensagem de bloqueio, só depois de confirmar
via `instructions_file_path` que o arquivo existe). `instructions_section(nome)`
generaliza a extração de bloco marcado
(`<!-- conformidade-<nome>-inicio/-fim -->`), usada por toda peça (2 a
7) e por `mandatory_reading_section()`, que passa a ser só
`instructions_section "leitura-obrigatoria"` -- nome de bloco mantido
igual ao de hoje, por compatibilidade com projeto hospedeiro já
instalado. `CONFORMIDADE_LEITURA_MARCADOR_INICIO`/`_FIM` e
`mandatory_reading_claude_md_path()` removidas de `lib/common.sh`.
`pre_mandatory_reading_guard.sh` e `pre_commit_hygiene.sh` (item 9)
passam a usar `instructions_file_path()`/`instructions_file_relpath()`,
fechando o bug do pathspec fixo. `scripts/hooks/commit-msg` (runtime
POSIX próprio, sem `jq` garantido) lê o mesmo marcador com código
próprio -- não pode dar `source` em `lib/common.sh`/`lib/convencao.sh`,
que dependem de `jq` (ver decisions/0049).

## Consequências

- `bash -n` sem erro em `lib/common.sh`, `lib/convencao.sh`,
  `pre_mandatory_reading_guard.sh`, `pre_commit_hygiene.sh` e
  `scripts/hooks/commit-msg`.
- Projeto hospedeiro sem `.claude/instrucoes-caminho`: nenhum mecanismo
  de peça 1 a 7 aciona nada -- falha fechada, nunca adivinhação
  silenciosa.
- `pre_commit_hygiene.sh` item 9 passa a disparar pra qualquer caminho
  real do arquivo de instruções, não só `.claude/CLAUDE.md`.
- Duplicação de parser entre este módulo (bash+`jq`) e
  `scripts/hooks/commit-msg` (POSIX) aceita, não eliminada -- ver
  `tasks.md`.
- Teste ao vivo, numa sessão nova dentro de um projeto hospedeiro
  real, ainda pendente -- ver `tasks.md`.
