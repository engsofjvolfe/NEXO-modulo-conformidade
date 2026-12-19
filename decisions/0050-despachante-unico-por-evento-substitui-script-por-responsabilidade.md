# ADR 0050 — despachante único por evento substitui script por responsabilidade

*Em resumo:* `dispatch_pretooluse.sh` e `dispatch_posttooluse.sh` (dois
arquivos novos) passam a ser os únicos arquivos deste módulo ligados,
em `.claude/settings.json`, aos eventos `PreToolUse` e `PostToolUse` --
cada um cobre, internamente, tudo que antes era um script por
responsabilidade (doze arquivos ao todo, listados em "Consequências").
Nenhuma peça genérica (`lib/convencao.sh`) ou função de `lib/common.sh`
muda -- a mudança é só de quantos arquivos, dentro deste módulo, leem
o formato de entrada de uma ferramenta de IA e decidem o que chamar.

## Status

Aceito.

## Contexto

Antes desta rodada, doze scripts diferentes apareciam em
`.claude/settings.json`, cada um ligado direto a um evento
(`PreToolUse` ou `PostToolUse`) e, nos casos com `matcher`/`if`, a um
recorte de ferramenta/comando. Cada um desses doze arquivos é, ao
mesmo tempo, (a) a leitura do JSON de entrada que o Claude Code entrega
e (b) a lógica de qual peça genérica chamar com qual campo -- as duas
coisas misturadas no mesmo arquivo, repetidas doze vezes.

Nenhuma peça genérica já sabia o que é o Claude Code -- isso nunca foi
o problema. O problema é que portar este módulo pra outra ferramenta
(outro formato de evento/entrada) significava reescrever doze arquivos
pequenos, cada um com sua própria cópia de "ler entrada, decidir o que
chamar", em vez de um arquivo só por evento.

Alternativas reais consideradas:

- **Manter os doze arquivos como estão** -- descartada: cada um mistura
  leitura de entrada específica de uma ferramenta com lógica de
  decisão; trocar de ferramenta exigiria tocar doze pontos, não um.
- **Um arquivo central por módulo (um só, pra todo evento)** --
  descartada: eventos diferentes (`PreToolUse`, `PostToolUse`) têm
  formato de entrada e papel diferentes; juntar os dois num arquivo só
  obrigaria uma ramificação extra por evento dentro dele, sem ganho
  real sobre já ter um arquivo por evento.
- **Um despachante por evento, cada um cobrindo todas as
  responsabilidades daquele evento internamente, em seções isoladas**
  -- escolhida: um arquivo por evento é o quanto a própria distribuição
  do Claude Code (`settings.json` aponta um comando por entrada de
  evento) já exige como unidade mínima; dentro dele, cada seção roda
  numa subshell `( ... )` seguida de `EC=$?; [[ $EC -ne 0 ]] && exit
  $EC`, pra uma seção bloquear (`block()`, que sai com código 2) sem
  derrubar as seções seguintes por engano -- replica o comportamento de
  antes (vários comandos encadeados em `settings.json`, o primeiro que
  bloqueia vence) sem precisar de vários arquivos.

## Decisão

`dispatch_pretooluse.sh` cobre, em seções sequenciais: leitura manual
obrigatória (toda ferramenta), guarda de busca ampla (toda ferramenta
com `tool_input.command`), segurança de edição (`Write`/`Edit`),
higiene de commit, regras de git/gh, revisão e descrição de PR, e
checagem de preview (as últimas quatro, só `Bash`, cada uma com o
próprio auto-portão, reconhecendo o comando real em vez de depender de
`matcher`/`if` em `settings.json`). `dispatch_posttooluse.sh` cobre:
rastro de edição (`Write`/`Edit`), rastro de leitura (`Read`), e log de
preview mais lembrete de pós-merge (`Bash`, cada um com o próprio
auto-portão). `.claude/settings.json` passa a ter só uma entrada
`matcher: "*"` por evento, apontando pro despachante correspondente --
os blocos `AskUserQuestion` (nega sempre) e `Write|Edit` tipo `agent`
(julgamento de segunda camada, fora de escopo desta rodada) continuam
como estavam, assim como todo o resto do arquivo (`UserPromptSubmit`,
`SessionStart`, `WorktreeCreate`/`Remove`, `Stop`, `statusLine`).

Nenhuma peça genérica (`lib/convencao.sh`) ou função de `lib/common.sh`
muda nesta rodada -- os dois despachantes dão `source` nos mesmos dois
arquivos que os doze scripts antigos já davam. Trocar de ferramenta no
futuro significa escrever um novo par de arquivos equivalente a estes
dois (lendo o formato de entrada da outra ferramenta, chamando as
mesmas peças), não tocar em `lib/convencao.sh` nem em `lib/common.sh`.

## Consequências

- Arquivos removidos, substituídos de verdade pelos dois despachantes:
  `pre_mandatory_reading_guard.sh`, `pre_search_guard.sh`,
  `pre_edit_safety.sh`, `pre_commit_hygiene.sh`, `pre_git_rules.sh`,
  `pre_pr_review_check.sh`, `pre_pr_description_check.sh`,
  `pre_preview_check.sh`, `post_edit_track.sh`, `post_read_track.sh`,
  `post_preview_track.sh`, `post_merge_reminder.sh`.
- Comentários em arquivos que citavam algum desses doze pelo nome
  (`user_prompt_submit.sh`, `worktree_remove_cleanup.sh`,
  `scripts/hooks/commit-msg`, `COMO-USAR.md`) atualizados pra apontar
  pra seção correspondente dentro do despachante novo.
- `bash -n` sem erro nos dois despachantes; `jq empty
  .claude/settings.json` sem erro depois da edição.
- Teste ao vivo, numa sessão nova que já carregue os dois despachantes
  desde o início (limitação de sempre -- configuração de gancho não
  recarrega na mesma sessão que a edita), ainda pendente -- ver
  `tasks.md`.
