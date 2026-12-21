#!/bin/bash
# post_enterworktree_fix.sh -- evento: PostToolUse, filtro: EnterWorktree
#
# Rede de seguranca final pra worktree nova, pra quando o gancho
# WorktreeCreate (worktree_create_setup.sh) nao e chamado de verdade --
# achado ao vivo, confirmado por teste direto: a ferramenta EnterWorktree
# criou uma worktree usando o mecanismo embutido dela mesma (branch com
# prefixo "worktree-", nascida 152 commits atras da ponta real de
# origin/develop) mesmo com o gancho WorktreeCreate certo e registrado
# em settings.json -- prova de que o registro sozinho nao garante que o
# gancho e chamado. Esta é a mesma falha que causou duas tarefas
# diferentes, em sessoes diferentes, resolverem a mesma pendencia sem
# saber uma da outra (RASTREIO/worktrees/enterworktree_parte_de_main.md).
#
# PostToolUse nao bloqueia nada (so acrescenta contexto, ver
# documentacao oficial) -- por isso este gancho corrige sozinho, em vez
# de só avisar: reseta a branch pra ponta real de origin/develop quando
# for seguro (nenhum commit proprio ainda), e recria os atalhos locais
# (.claude/hooks, .claude/agents etc.) que o mecanismo embutido nao
# traz. Só avisa, sem tocar em nada, quando já existe commit próprio --
# nunca descarta trabalho.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

WT_NAME=$(hook_new_worktree_name)
[[ -z "$WT_NAME" ]] && exit 0

WT_PATH="${HOST_PROJECT_DIR}/.claude/worktrees/${WT_NAME}"
[[ -d "$WT_PATH" ]] || exit 0

# Sem papel=integracao declarado em .claude/regras-locais.md, não aciona.
BRANCH_INTEGRACAO=$(branch_do_papel integracao)
[[ -z "$BRANCH_INTEGRACAO" ]] && exit 0

git -C "$HOST_PROJECT_DIR" fetch origin "$BRANCH_INTEGRACAO" >/dev/null 2>&1
REAL_TIP=$(git -C "$HOST_PROJECT_DIR" rev-parse "origin/${BRANCH_INTEGRACAO}" 2>/dev/null)
WT_HEAD=$(git -C "$WT_PATH" rev-parse HEAD 2>/dev/null)

ensure_worktree_links "$WT_PATH"

[[ -z "$REAL_TIP" || -z "$WT_HEAD" || "$WT_HEAD" == "$REAL_TIP" ]] && exit 0

if git -C "$WT_PATH" merge-base --is-ancestor "$WT_HEAD" "$REAL_TIP" 2>/dev/null; then
  git -C "$WT_PATH" reset --hard "$REAL_TIP" >/dev/null 2>&1
  jq -n --arg tip "$REAL_TIP" --arg ref "origin/${BRANCH_INTEGRACAO}" '{
    hookSpecificOutput: {
      hookEventName: "PostToolUse",
      additionalContext: ("Achado mecanico (post_enterworktree_fix.sh): esta worktree nasceu fora da ponta real de " + $ref + " -- o gancho WorktreeCreate nao foi chamado desta vez. Corrigida sozinha, resetada para " + $tip + ". Nenhuma acao manual necessaria.")
    }
  }'
else
  jq -n --arg tip "$REAL_TIP" --arg head "$WT_HEAD" --arg ref "origin/${BRANCH_INTEGRACAO}" '{
    hookSpecificOutput: {
      hookEventName: "PostToolUse",
      additionalContext: ("ATENCAO (post_enterworktree_fix.sh): esta worktree esta desatualizada em relacao a " + $ref + " (" + $head + " vs " + $tip + ") e ja tem commit proprio -- NAO corrigida sozinha, pra nao descartar trabalho. Avaliar manualmente (git rebase/merge contra " + $ref + ") antes de continuar.")
    }
  }'
fi
exit 0
