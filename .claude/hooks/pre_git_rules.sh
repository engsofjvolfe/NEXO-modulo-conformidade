#!/bin/bash
# pre_git_rules.sh -- evento: PreToolUse, filtro: Bash(git *) e Bash(gh pr create *)

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

COMMAND=$(hook_command)
CWD=$(normalize_path "$(hook_cwd)")
TRANSCRIPT=$(hook_transcript_path)

# Auto-portao: confirma de novo que o comando e git ou gh, sem depender
# so do filtro se do settings.json (que falha aberto em comando
# complexo, como um heredoc de varias linhas).
if ! echo "$COMMAND" | grep -Eq '\bgit\b|\bgh\b'; then
  exit 0
fi

BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null)

# Nomes de branch protegida vêm de .claude/regras-locais.md -- nunca
# "develop"/"main" fixo aqui.
BRANCH_E_PROTEGIDA=false
branch_e_protegida "$BRANCH" && BRANCH_E_PROTEGIDA=true
BRANCH_INTEGRACAO=$(branch_do_papel integracao)

IS_REWRITE=false
if echo "$COMMAND" | grep -Eq '\brebase\b|\bcommit[[:space:]]+--amend\b|\breset[[:space:]]+--hard\b|\bpush[[:space:]]+--force\b|[[:space:]]-f([[:space:]]|$)'; then
  IS_REWRITE=true
fi

# 1) Reescrever histórico em develop/main -- AUTORIZO-TRAVA nunca
# libera isso, de propósito (ver abaixo); só libera com a frase
# própria AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN, mais rara, exigindo o
# mesmo motivo real que AUTORIZO-TRAVA já exige (user_prompt_submit.sh).
if $BRANCH_E_PROTEGIDA && $IS_REWRITE; then
  if confirmation_confirmed "sobrescrever-develop-main"; then
    log_override "pre_git_rules" "reescrita de histórico em $BRANCH: $(cat "${CONFIRM_DIR}/sobrescrever-develop-main" 2>/dev/null)"
  else
    block "reescrita de histórico" "reescrever histórico não é permitido em $BRANCH (branch protegida) -- AUTORIZO-TRAVA não libera isso, de propósito (risco grande demais pra confirmação genérica de rotina). Só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN: <motivo real>."
  fi
fi

# 1b) Commit novo direto em develop/main -- mesma exceção estreita da
# regra 1 acima (AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN, nunca
# AUTORIZO-TRAVA). Todo trabalho novo nasce numa branch de tarefa, numa worktree própria;
# develop/main só recebem conteúdo por "git merge --no-ff" (Passo 7 do
# fluxo completo), nunca por "git commit" direto. Cuidado: o merge em
# si roda com develop como branch atual e produz um commit de merge --
# isso não pode ser bloqueado.
#
# Achado ao vivo: quando "git merge --no-ff" encontra conflito, ele
# para sem commitar -- terminar a mesclagem depois de resolver o
# conflito exige um "git commit" em comando separado, sem a palavra
# "merge" nele. A checagem original só olhava se "merge" aparecia no
# MESMO comando que "commit", então esse caso real (conflito, muito
# comum) caía nesta regra por engano, travando um passo que o próprio
# comentário acima já dizia que "não pode ser bloqueado". Corrigido:
# reconhece esse caso também checando MERGE_HEAD -- um arquivo que o
# git cria assim que "git merge" começa e só apaga quando a mesclagem
# termina (por commit ou por "git merge --abort"). Existir esse
# arquivo é a forma correta e padrão do git de saber "uma mesclagem
# está em andamento agora", sem depender do texto do comando.
GIT_DIR=$(git -C "$CWD" rev-parse --git-dir 2>/dev/null)
MERGE_EM_ANDAMENTO=false
[[ -n "$GIT_DIR" && -f "$GIT_DIR/MERGE_HEAD" ]] && MERGE_EM_ANDAMENTO=true
if $BRANCH_E_PROTEGIDA && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+commit\b' && ! echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b' && ! $MERGE_EM_ANDAMENTO; then
  if confirmation_confirmed "sobrescrever-develop-main"; then
    log_override "pre_git_rules" "commit direto em $BRANCH: $(cat "${CONFIRM_DIR}/sobrescrever-develop-main" 2>/dev/null)"
  else
    block "commit direto em branch protegida" "commit novo direto em $BRANCH não é permitido -- AUTORIZO-TRAVA não libera isso, de propósito. Todo trabalho nasce numa branch de tarefa, numa worktree própria (ver regras gerais do projeto, secao Trabalho em multiplas frentes); $BRANCH só recebe conteúdo por 'git merge --no-ff', nunca por 'git commit' direto. Se for mesmo necessário, só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN: <motivo real>."
  fi
fi

# 2) Merge sem --no-ff na branch de integração (papel=integracao).
if [[ -n "$BRANCH_INTEGRACAO" && "$BRANCH" == "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  if ! echo "$COMMAND" | grep -q -- '--no-ff'; then
    block "merge sem --no-ff" "merge em $BRANCH_INTEGRACAO sempre usa --no-ff. Só adicionar a flag, não precisa de autorização."
  fi
fi

# 3) Base do PR não pode ser a branch estavel (papel=estavel).
BRANCH_ESTAVEL=$(branch_do_papel estavel)
if [[ -n "$BRANCH_ESTAVEL" ]] && echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+create\b'; then
  if echo "$COMMAND" | grep -Eq "\-\-base[[:space:]]+${BRANCH_ESTAVEL}\b"; then
    block "PR com base errada" "PR nunca vai direto pra $BRANCH_ESTAVEL, sempre pra $BRANCH_INTEGRACAO."
  fi
fi

# gradlew --stop automático antes de remover worktree via comando
# manual (defesa em profundidade -- o hook nativo WorktreeRemove
# cobre o caminho --worktree, este cobre o "git worktree remove"
# digitado à mão, que é como o CLAUDE.md deste projeto instrui)
if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+remove\b'; then
  WT_PATH=$(echo "$COMMAND" | sed -E 's#.*worktree[[:space:]]+remove[[:space:]]+##' | awk '{print $1}')
  FULL_WT_PATH="${CWD}/${WT_PATH}"
  if [[ -f "${FULL_WT_PATH}/gradlew" ]]; then
    (cd "${FULL_WT_PATH}" && ./gradlew --stop) >/dev/null 2>&1
  fi
fi

# A partir daqui: checagens heurísticas, autorizáveis com AUTORIZO-TRAVA
if is_authorized; then
  log_override "pre_git_rules" "$(authorized_reason)"
  exit 0
fi

# 4) Investigar antes de reescrever (qualquer branch)
if $IS_REWRITE && [[ -f "$TRANSCRIPT" ]]; then
  if ! grep -Eq 'git log|git reflog|git ls-remote|git fetch' "$TRANSCRIPT"; then
    block "investigar antes de reescrever" "antes de reescrever histórico, confira o estado real primeiro (git log, git reflog, git ls-remote ou git fetch). Se já conferiu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 5) Trocar de branch fora de worktree
if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+(checkout|switch)\b' && [[ "$CWD" != *"/.claude/worktrees/"* ]]; then
  if ! echo "$COMMAND" | grep -Eq '\bcheckout\b.*--[[:space:]]'; then
    block "branch fora de worktree" "trocar de branch fora de uma worktree. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 6) Merge em develop sem PR de verdade por trás -- CLAUDE.md, Trabalho
# em múltiplas frentes: "nunca commitar/mergear direto sem passar por
# PR, mesmo sendo projeto de um só dono". A checagem 2 (acima) já
# confere --no-ff; esta confere que o branch mesclado teve um PR
# (aberto, fechado ou já mesclado -- qualquer estado conta, o que
# importa é ter existido o ponto de checagem) antes desse momento.
if [[ -n "$BRANCH_INTEGRACAO" && "$BRANCH" == "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  MERGE_TARGET=$(echo "$COMMAND" | sed -E 's/.*\bmerge\b//' | tr ' ' '\n' | grep -Ev '^-' | grep -v '^$' | head -n 1)
  if [[ -n "$MERGE_TARGET" ]]; then
    PR_COUNT=$(gh pr list --state all --head "$MERGE_TARGET" --json number 2>/dev/null | jq 'length' 2>/dev/null)
    if [[ "${PR_COUNT:-0}" -eq 0 ]]; then
      block "merge sem PR" "nenhum PR (aberto, fechado ou mesclado) encontrado com origem no branch '$MERGE_TARGET' -- CLAUDE.md exige PR sempre antes de mesclar em $BRANCH_INTEGRACAO, nunca merge direto. Se isso for engano (gh não autenticado, PR criado por outro caminho), use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 7) "git worktree add" manual com ref local da branch de integração,
# nunca "origin/<branch>" -- mesma checagem de worktree_create_setup.sh,
# pro caminho manual (fora de EnterWorktree).
if [[ -n "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+add\b' && echo "$COMMAND" | grep -Eq "(^|[[:space:]])${BRANCH_INTEGRACAO}([[:space:]]|\$)" && ! echo "$COMMAND" | grep -q "origin/${BRANCH_INTEGRACAO}"; then
  block "worktree pode nascer desatualizada" "'git worktree add' com base '$BRANCH_INTEGRACAO' (ref local) pode criar uma worktree atrasada em relação ao remoto -- já aconteceu de verdade (uma worktree nasceu 11 minutos depois de uma mesclagem já aceita no remoto). Rode 'git fetch origin $BRANCH_INTEGRACAO' e use 'origin/$BRANCH_INTEGRACAO' como base em vez de '$BRANCH_INTEGRACAO'. Se isso for engano (ref local já confirmada fresca agora mesmo), use AUTORIZO-TRAVA: <motivo>."
fi

exit 0
