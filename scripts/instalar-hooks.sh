#!/bin/sh
# Liga os hooks de scripts/hooks/ neste repositorio (uma vez so --
# vale pra todas as worktrees, porque elas compartilham a mesma
# configuracao de git). Rodar direto: scripts/instalar-hooks.sh

set -e

raiz=$(git rev-parse --show-toplevel)
# Sempre a pasta de hooks do proprio modulo, nunca uma copia dentro do
# projeto (decisions/0066) -- vale pro repositorio do modulo e pra
# qualquer projeto que o chame.
pasta_hooks="$(cd "$(dirname "$0")/hooks" && pwd)"
git -C "$raiz" config core.hooksPath "$pasta_hooks"

echo "Hooks ligados: $pasta_hooks agora e o diretorio de hooks deste repositorio."
