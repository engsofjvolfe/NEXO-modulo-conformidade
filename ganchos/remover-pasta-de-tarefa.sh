#!/bin/bash
# remover-pasta-de-tarefa.sh -- momento: a ferramenta de IA vai remover
# uma pasta de tarefa (worktree) que criar-pasta-de-tarefa.sh criou.
#
# Faz a remoção inteira, simétrica à criação: primeiro o que o projeto
# declarar em "worktree: antes-de-remover" (peça 10 -- o mesmo cuidado
# que antes-da-acao.sh, seção 3b, tem na remoção manual, `git worktree
# remove` digitado no terminal), depois a própria worktree, pelo git, sem
# forçar: pasta com mudança fora de commit ou arquivo novo fica, e a
# remoção falha com o motivo -- quem decide o que fazer com esse trabalho
# é a pessoa. A branch da pasta fica (pode ter commit que não foi pra
# lugar nenhum). Pasta que já não existe: nada a fazer. Caminho da
# worktree: entrada caminho-da-pasta-de-tarefa.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

WT_PATH=$(normalize_path "$(entrada caminho-da-pasta-de-tarefa)")
[[ -n "$WT_PATH" && -d "$WT_PATH" ]] || exit 0

if paths_equal "$WT_PATH" "$HOST_PROJECT_DIR"; then
  echo "remover-pasta-de-tarefa.sh: '$WT_PATH' é a pasta principal do projeto, nunca uma pasta de tarefa -- nada foi removido." >&2
  exit 1
fi

while IFS= read -r RODADO; do
  [[ -z "$RODADO" ]] && continue
  echo "$(date -u +%FT%TZ) $RODADO, antes de remover $WT_PATH (via gancho de remoção)" >> "${STATE_DIR}/worktree-cleanup.log"
done < <(worktree_rodar_antes_de_remover "$WT_PATH")

if ! ERRO_REMOCAO=$(git -C "$HOST_PROJECT_DIR" worktree remove -- "$WT_PATH" 2>&1); then
  echo "remover-pasta-de-tarefa.sh: a pasta de tarefa '$WT_PATH' não foi removida: ${ERRO_REMOCAO//$'\n'/ } -- mudança fora de commit, arquivo novo, pasta trancada ou pasta que não é worktree do projeto ficam; quem decide o que fazer com elas é a pessoa." >&2
  exit 1
fi
echo "$(date -u +%FT%TZ) worktree removida: $WT_PATH (via gancho de remoção)" >> "${STATE_DIR}/worktree-cleanup.log"

exit 0
