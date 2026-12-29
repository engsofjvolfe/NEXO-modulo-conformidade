#!/bin/bash
# depois-de-entrar-na-pasta-de-tarefa.sh -- momento: depois de a IA
# entrar numa pasta de tarefa (worktree) por um mecanismo da própria
# ferramenta dela, que pode criar a worktree sem chamar
# criar-pasta-de-tarefa.sh. Achado ao vivo, confirmado por teste
# direto: uma worktree nasceu pelo mecanismo embutido de uma ferramenta
# (branch com prefixo "worktree-", 152 commits atrás da ponta real da
# branch de integração no remoto) mesmo com o gancho de criação
# registrado -- o registro sozinho não garante que o gancho é chamado.
# Esta é a mesma falha que causou duas tarefas diferentes, em sessões
# diferentes, resolverem a mesma pendência sem saber uma da outra.
#
# Este momento não bloqueia nada (só avisa) -- por isso este gancho
# corrige sozinho, em vez de só avisar: reseta a branch pra ponta real
# da branch de integração quando for seguro (nenhum commit próprio
# ainda). A ponta real é a mesma de criar-pasta-de-tarefa.sh
# (ponta_da_branch, lib/convencao.sh): a cópia do remoto, buscada agora,
# quando a branch existe lá; senão, a local. Remoto que não responde:
# sem ponta conhecida, nada a corrigir. Só avisa, sem tocar em nada,
# quando já existe commit próprio -- nunca descarta trabalho. Nome da
# worktree: entrada pasta-de-tarefa-pedida; pasta de tarefas: peça 10
# (worktree: pasta).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

WT_NAME=$(entrada pasta-de-tarefa-pedida)
[[ -z "$WT_NAME" ]] && exit 0

PASTA_TAREFAS=$(worktree_pasta)
[[ -z "$PASTA_TAREFAS" ]] && exit 0
WT_PATH="${PASTA_TAREFAS}/${WT_NAME}"
[[ -d "$WT_PATH" ]] || exit 0

BRANCH_INTEGRACAO=$(branch_do_papel "integracao")
[[ -z "$BRANCH_INTEGRACAO" ]] && exit 0

PONTA=$(ponta_da_branch "$BRANCH_INTEGRACAO" "$HOST_PROJECT_DIR" 2>/dev/null) || exit 0
REAL_TIP=$(git -C "$HOST_PROJECT_DIR" rev-parse "$PONTA" 2>/dev/null)
WT_HEAD=$(git -C "$WT_PATH" rev-parse HEAD 2>/dev/null)

[[ -z "$REAL_TIP" || -z "$WT_HEAD" || "$WT_HEAD" == "$REAL_TIP" ]] && exit 0

if git -C "$WT_PATH" merge-base --is-ancestor "$WT_HEAD" "$REAL_TIP" 2>/dev/null; then
  git -C "$WT_PATH" reset --hard "$REAL_TIP" >/dev/null 2>&1
  saida_aviso "depois-de-entrar-na-pasta-de-tarefa" "Achado mecanico (depois-de-entrar-na-pasta-de-tarefa.sh): esta worktree nasceu fora da ponta real de ${PONTA} -- o gancho de criar pasta de tarefa (criar-pasta-de-tarefa.sh) nao foi chamado desta vez. Corrigida sozinha, resetada para ${REAL_TIP}. Nenhuma acao manual necessaria."
else
  saida_aviso "depois-de-entrar-na-pasta-de-tarefa" "ATENCAO (depois-de-entrar-na-pasta-de-tarefa.sh): esta worktree esta desatualizada em relacao a ${PONTA} (${WT_HEAD} vs ${REAL_TIP}) e ja tem commit proprio -- NAO corrigida sozinha, pra nao descartar trabalho. Avaliar manualmente (git rebase/merge contra ${PONTA}) antes de continuar."
fi
exit 0
