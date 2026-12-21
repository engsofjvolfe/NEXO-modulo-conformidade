#!/bin/bash
# statusline.sh
#
# Uso pouco comum de um recurso feito pra outra coisa: statusLine
# existe oficialmente pra mostrar custo/contexto/modelo. Nada impede
# de usar a mesma barra, sempre visível, sem precisar apertar nada,
# pra mostrar se as regras do arquivo de instruções do projeto
# hospedeiro estão sendo seguidas AGORA --
# não só quando algo falha.

# Formato de entrada deste evento é diferente de todo o resto -- usa
# read_statusline_input (lib/common.sh) em vez de read_input, nenhum
# nome de campo específico de ferramenta aparece aqui.
source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"

read_statusline_input
CWD="$STATUSLINE_CWD"
WORKTREE="$STATUSLINE_WORKTREE"
PR_NUM="$STATUSLINE_PR_NUMBER"
PR_STATE="$STATUSLINE_PR_REVIEW_STATE"

STATE_DIR="${HOST_PROJECT_DIR}/.claude/hooks/state"
OVERRIDES_LOG="${STATE_DIR}/overrides.log"
# edit-order.log mora na pasta exclusiva desta sessão (ver
# init_session_state em lib/common.sh) -- nunca compartilhada entre
# sessões diferentes, mesmo rodando ao mesmo tempo em worktrees
# diferentes.
EDIT_LOG="${STATE_DIR}/sessions/${SESSION_ID:-sem-id}/edit-order.log"

RED='\033[31m'; YELLOW='\033[33m'; GREEN='\033[32m'; CYAN='\033[36m'; RESET='\033[0m'

BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null)

# Segmento 1: worktree e branch
if [[ -n "$WORKTREE" ]]; then
  SEG1="${GREEN}worktree: ${WORKTREE}${RESET}"
elif branch_e_protegida "$BRANCH"; then
  SEG1="${RED}FORA de worktree, em ${BRANCH}${RESET}"
else
  SEG1="${YELLOW}branch: ${BRANCH:-?} (sem worktree nomeada)${RESET}"
fi

# Segmento 2: PR aberto, se houver
SEG2=""
if [[ -n "$PR_NUM" ]]; then
  SEG2=" | ${CYAN}PR #${PR_NUM} (${PR_STATE:-?})${RESET}"
fi

# Segmento 3: autorizações usadas na sessão (contador -- não é ruim
# existir, é ruim existir demais sem ninguém olhar o log)
SEG3=""
if [[ -f "$OVERRIDES_LOG" ]]; then
  COUNT=$(wc -l < "$OVERRIDES_LOG" | tr -d ' ')
  [[ "$COUNT" -gt 0 ]] && SEG3=" | ${YELLOW}${COUNT} autorização(ões)${RESET}"
fi

# Segmento 4: último arquivo tocado (pra ver de relance se handoff.md
# realmente foi a última coisa, sem esperar o commit pra descobrir)
SEG4=""
if [[ -f "$EDIT_LOG" ]]; then
  LAST=$(tail -n 1 "$EDIT_LOG" | awk '{print $2}')
  [[ -n "$LAST" ]] && SEG4=" | último: $(basename "$LAST")"
fi

echo -e "${SEG1}${SEG2}${SEG3}${SEG4}"
