#!/bin/bash
# worktree_create_setup.sh -- evento nativo: WorktreeCreate
#
# Contrato real deste evento, confirmado por teste ao vivo (não só
# pela documentação): o Claude Code dispara este gancho ANTES de criar
# qualquer coisa em disco, só com o nome pedido (campo ".name") -- a
# entrada nunca traz um "worktree_path" pronto. Havendo gancho
# registrado pra este evento, é ELE quem fica responsável pela criação
# completa da worktree (não o mecanismo embutido da ferramenta
# EnterWorktree) -- sem devolver o caminho final por stdout, o Claude
# Code recusa a operação inteira ("hook succeeded but returned no
# worktree path").
#
# A branch nasce sempre da branch de integração (peça 8,
# lib/convencao.sh -- nome declarado no arquivo de instruções do
# projeto hospedeiro, nunca fixo aqui) quando houver uma declarada;
# sem declaração, usa o branch padrão que o mecanismo embutido adotaria
# sozinho -- achado antigo deste projeto, na época com nome fixo: esse
# branch padrão já saiu errado mais de uma vez.
#
# Depois de criar, chama ensure_worktree_links (lib/common.sh) pra
# recriar, dentro da worktree nova, os atalhos pra ferramenta interna
# que "git worktree add" não traz sozinho -- caminhos locais, fora do
# controle de versão (ver .gitignore, bloco de ferramentas internas).
# Ver decisions/0021 pro raciocínio completo desse mecanismo.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

WT_NAME=$(field '.name')
[[ -z "$WT_NAME" ]] && exit 0

WT_PATH="${CLAUDE_PROJECT_DIR}/.claude/worktrees/${WT_NAME}"
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")

if [[ ! -e "$WT_PATH" ]]; then
  if [[ -n "$BRANCH_INTEGRACAO" ]]; then
    # Busca a ponta real da branch de integração no remoto antes de criar a branch nova, e nasce
    # dela diretamente -- nunca da ref local, que pode estar atrasada em relação ao remoto se
    # ninguém tiver dado "git pull" na pasta principal recentemente. Achado real: uma worktree já
    # nasceu 11 minutos atrasada em relação a uma mesclagem que já tinha acontecido no remoto,
    # porque esta linha usava a ref local sem buscar atualização antes.
    git -C "$CLAUDE_PROJECT_DIR" fetch origin "$BRANCH_INTEGRACAO" 1>&2 || exit 1
    git -C "$CLAUDE_PROJECT_DIR" worktree add -b "$WT_NAME" "$WT_PATH" "origin/${BRANCH_INTEGRACAO}" 1>&2 || exit 1
  else
    git -C "$CLAUDE_PROJECT_DIR" worktree add -b "$WT_NAME" "$WT_PATH" 1>&2 || exit 1
  fi
fi

ensure_worktree_links "$WT_PATH"

echo "$WT_PATH"
exit 0
