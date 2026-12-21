#!/bin/bash
# remover-pasta-de-tarefa.sh -- momento: a ferramenta de IA vai remover
# uma pasta de tarefa (worktree) por mecanismo próprio dela.
#
# Reforço extra: a checagem que cobre a remoção manual
# (`git worktree remove` digitado no terminal) já está dentro de
# antes-da-acao.sh, seção 3b, e mecanismos de remoção próprios de uma
# ferramenta nem sempre chamam o gancho. Este gancho garante o mesmo
# cuidado (o que o projeto declarar em "worktree: antes-de-remover",
# peça 10) quando a remoção vem da ferramenta. Caminho da worktree:
# entrada caminho-da-pasta-de-tarefa.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

WT_PATH=$(entrada caminho-da-pasta-de-tarefa)

if [[ -n "$WT_PATH" ]]; then
  while IFS= read -r RODADO; do
    [[ -z "$RODADO" ]] && continue
    echo "$(date -u +%FT%TZ) $RODADO, antes de remover $WT_PATH (via gancho de remoção)" >> "${STATE_DIR}/worktree-cleanup.log"
  done < <(worktree_rodar_antes_de_remover "$WT_PATH")
fi

exit 0
