#!/bin/sh
# Liga os vigias de scripts/hooks/ no repositorio atual (uma vez so --
# vale pra todas as worktrees, porque elas compartilham a mesma
# configuracao de git), e, se informado, o arquivo de declaracao dele
# (relativo a raiz). Rodar direto:
#   scripts/instalar-hooks.sh [arquivo-de-declaracao]

set -e

raiz=$(git rev-parse --show-toplevel)
# Sempre a pasta de vigias do proprio modulo, nunca uma copia dentro do
# projeto (decisions/0066) -- vale pro repositorio do modulo e pra
# qualquer projeto que o chame.
pasta_hooks="$(cd "$(dirname "$0")/hooks" && pwd)"
git -C "$raiz" config core.hooksPath "$pasta_hooks"
echo "Vigias ligados: $pasta_hooks agora e o diretorio de hooks deste repositorio."

if [ -n "$1" ]; then
  git -C "$raiz" config conformidade.declaracoes "$1"
  echo "Arquivo de declaracao: $1"
fi
