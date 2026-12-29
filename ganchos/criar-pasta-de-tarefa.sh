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
# errado mais de uma vez. A ponta da branch de integração é a de
# ponta_da_branch (lib/convencao.sh): a cópia do remoto, buscada na hora,
# quando ela existe lá -- achado real: uma worktree já nasceu 11 minutos
# atrasada em relação a uma mesclagem que já tinha acontecido no remoto,
# porque usava a ref local sem buscar antes --; senão, a local. Nenhum
# nome de remoto fixo; sem remoto, a local é a única cópia.
#
# Sem de onde nascer, recusa (código 1) dizendo o caminho dentro das
# regras: repositório sem nenhum commit, ou branch de integração que não
# existe nem no remoto nem na pasta. Nunca cria commit nem branch
# sozinho -- seria efeito colateral de pedir uma pasta.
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
  BASE=""
  if [[ -n "$BRANCH_INTEGRACAO" ]]; then
    BASE=$(ponta_da_branch "$BRANCH_INTEGRACAO" "$HOST_PROJECT_DIR")
    if [[ $? -ge 2 ]]; then
      echo "criar-pasta-de-tarefa.sh: sem a ponta da branch de integração '$BRANCH_INTEGRACAO', a pasta de tarefa não foi criada. Confira o endereço e o acesso ao remoto (git remote -v) e peça a pasta de tarefa de novo." >&2
      exit 1
    fi
  fi
  # Sem ponta e sem nenhum commit no repositório: nada de onde a pasta
  # nasça. O caminho dentro das regras começa pelo primeiro commit, o
  # único commit direto aceito numa branch protegida
  # (commit_direto_em_branch_protegida).
  if [[ -z "$BASE" && -z "$(git -C "$HOST_PROJECT_DIR" rev-list -n 1 --all 2>/dev/null)" ]]; then
    ATUAL=$(git -C "$HOST_PROJECT_DIR" symbolic-ref --quiet --short HEAD 2>/dev/null)
    echo "criar-pasta-de-tarefa.sh: o repositório ainda não tem nenhum commit, e uma pasta de tarefa nasce de um commit. Caminho dentro das regras: faça o primeiro commit na branch atual ('${ATUAL}'), que pode ser vazio (git commit --allow-empty) -- o primeiro commit de um repositório é o único commit direto aceito numa branch protegida${BRANCH_INTEGRACAO:+; depois crie a branch de integração a partir dela (git branch $BRANCH_INTEGRACAO $ATUAL)}; e peça a pasta de tarefa de novo." >&2
    exit 1
  fi
  # Branch de integração que não existe nem no remoto nem na pasta: não é
  # criada sozinha -- diz como, a partir da branch estável declarada (se
  # houver), e como enviá-la ao remoto (se houver).
  if [[ -n "$BRANCH_INTEGRACAO" && -z "$BASE" ]]; then
    ESTAVEL=$(branch_do_papel "estavel")
    if [[ -n "$ESTAVEL" ]]; then
      CRIACAO="a partir da branch estável (git branch $BRANCH_INTEGRACAO $ESTAVEL)"
    else
      CRIACAO="a partir da branch de onde o trabalho começa (git branch $BRANCH_INTEGRACAO <branch>)"
    fi
    REMOTO=$(remoto_da_branch "$BRANCH_INTEGRACAO" "$HOST_PROJECT_DIR")
    REMOTOS=$(git -C "$HOST_PROJECT_DIR" remote 2>/dev/null | tr '\n' ' ' | sed 's/ $//')
    ENVIO=""
    if [[ -n "$REMOTO" ]]; then
      ENVIO="; depois envie-a ao remoto (git push -u $REMOTO $BRANCH_INTEGRACAO)"
    elif [[ -n "$REMOTOS" ]]; then
      ENVIO="; depois envie-a ao remoto de onde as pastas de tarefa devem nascer (git push -u <remoto> $BRANCH_INTEGRACAO -- remotos: $REMOTOS)"
    fi
    echo "criar-pasta-de-tarefa.sh: a pasta de tarefa nasce da branch de integração '$BRANCH_INTEGRACAO', que ainda não existe. Caminho dentro das regras: crie-a ${CRIACAO}${ENVIO}; e peça a pasta de tarefa de novo." >&2
    exit 1
  fi
  git -C "$HOST_PROJECT_DIR" worktree add -b "$WT_NAME" "$WT_PATH" ${BASE:+"$BASE"} 1>&2 || exit 1
fi


echo "$WT_PATH"
exit 0
