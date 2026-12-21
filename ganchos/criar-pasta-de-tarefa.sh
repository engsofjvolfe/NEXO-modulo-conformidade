#!/bin/bash
# criar-pasta-de-tarefa.sh -- momento: a ferramenta de IA pede uma
# pasta de tarefa (worktree) nova.
#
# Contrato do módulo: recebe só o nome pedido (entrada
# nome-da-pasta-de-tarefa), cria a worktree completa dentro da pasta de
# tarefas declarada pelo projeto (peça 10, worktree: pasta) e devolve o
# caminho final na saída padrão, sem mais nada. Sem pasta de tarefas
# declarada, recusa (código de saída 1).
#
# A branch nasce sempre da branch de integração (peça 8,
# lib/convencao.sh -- nome declarado no arquivo de instruções do
# projeto hospedeiro, nunca fixo aqui) quando houver uma declarada;
# sem declaração, usa o branch atual -- achado antigo deste projeto, na
# época com nome fixo: o branch padrão de um mecanismo embutido já saiu
# errado mais de uma vez.
#
# Nada é copiado nem ligado dentro da worktree nova: o módulo lê regras
# e estado da pasta principal do repositório (decisions/0066).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

WT_NAME=$(entrada nome-da-pasta-de-tarefa)
[[ -z "$WT_NAME" ]] && exit 0

PASTA_TAREFAS=$(worktree_pasta)
if [[ -z "$PASTA_TAREFAS" ]]; then
  echo "criar-pasta-de-tarefa.sh: nenhuma pasta de tarefas declarada pelo projeto (worktree: pasta caminho=...)." >&2
  exit 1
fi
WT_PATH="${PASTA_TAREFAS}/${WT_NAME}"
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")

if [[ ! -e "$WT_PATH" ]]; then
  if [[ -n "$BRANCH_INTEGRACAO" ]]; then
    # Busca a ponta real da branch de integração no remoto antes de criar a branch nova, e nasce
    # dela diretamente -- nunca da ref local, que pode estar atrasada em relação ao remoto se
    # ninguém tiver dado "git pull" na pasta principal recentemente. Achado real: uma worktree já
    # nasceu 11 minutos atrasada em relação a uma mesclagem que já tinha acontecido no remoto,
    # porque esta linha usava a ref local sem buscar atualização antes.
    git -C "$HOST_PROJECT_DIR" fetch origin "$BRANCH_INTEGRACAO" 1>&2 || exit 1
    git -C "$HOST_PROJECT_DIR" worktree add -b "$WT_NAME" "$WT_PATH" "origin/${BRANCH_INTEGRACAO}" 1>&2 || exit 1
  else
    git -C "$HOST_PROJECT_DIR" worktree add -b "$WT_NAME" "$WT_PATH" 1>&2 || exit 1
  fi
fi


echo "$WT_PATH"
exit 0
