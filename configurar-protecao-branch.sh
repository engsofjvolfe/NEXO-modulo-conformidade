#!/bin/bash
# configurar-protecao-branch.sh
#
# Roda uma vez, fora de qualquer sessão de IA, direto no seu terminal,
# da pasta do projeto (precisa do `gh` autenticado com permissão de
# admin no repositório). Configura no GitHub -- não no seu computador --
# a única camada que ninguém localmente consegue burlar sozinho: proteção
# de branch no servidor, pra cada branch que o projeto declara protegida
# (peça 8, lib/convencao.sh -- nenhum nome de branch fixo aqui).

set -eo pipefail

source "$(dirname "$0")/ganchos/lib/common.sh"
source "$(dirname "$0")/ganchos/lib/convencao.sh"
iniciar_pelo_git "$(pwd)"

mapfile -t BRANCHES < <(branches_protegidas_nomes)
if [[ ${#BRANCHES[@]} -eq 0 ]]; then
  echo "Nenhuma branch protegida declarada no arquivo de declaração do projeto (bloco branches-protegidas, peça 8 de COMO-USAR.md) -- nada a configurar. Rode da pasta do projeto, depois do instalador." >&2
  exit 1
fi

REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
echo "Configurando proteção de branch em: $REPO"

# -F (campo com tipo): null, true, false e números chegam ao GitHub como
# valores JSON, não como texto.
for BRANCH in "${BRANCHES[@]}"; do
  echo "-- $BRANCH --"
  gh api -X PUT "repos/$REPO/branches/$BRANCH/protection" \
    -H "Accept: application/vnd.github+json" \
    -F "required_status_checks=null" \
    -F "enforce_admins=true" \
    -F "required_pull_request_reviews[required_approving_review_count]=0" \
    -F "restrictions=null" \
    -F "allow_force_pushes=false" \
    -F "allow_deletions=false" \
    -F "required_linear_history=false"
done

echo "Pronto. ${BRANCHES[*]} agora recusam force-push e exclusão vindos do GitHub, não importa a ferramenta usada."
