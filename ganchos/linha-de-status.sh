#!/bin/bash
# linha-de-status.sh -- momento: a ferramenta de IA pede o texto da
# linha de status.
#
# Mostra, sempre visível, sem precisar apertar nada, se as regras do
# projeto hospedeiro estão sendo seguidas AGORA -- não só quando algo
# falha: em que worktree/branch a sessão está, PR aberto, quantas
# autorizações já foram usadas, último arquivo editado. Dados da
# entrada: pasta-atual, pasta-de-tarefa-atual, pr-numero, pr-estado.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"

read_input
CWD=$(normalize_path "$(entrada pasta-atual)")
WORKTREE=$(entrada pasta-de-tarefa-atual)
PR_NUM=$(entrada pr-numero)
PR_STATE=$(entrada pr-estado)
# OVERRIDES_LOG e EDIT_LOG (este, na pasta exclusiva desta sessão)
# vêm de read_input (iniciar_estado e init_session_state, lib/common.sh).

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
