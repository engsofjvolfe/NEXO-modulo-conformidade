#!/bin/bash
# Cadeia do fluxo de um arquivo, pela declaração do projeto
# (decisions/0068) -- usada pelo julgamento de edição de cada projeto.
# Lista, um por linha, "<id> <caminho absoluto>" de cada documento de
# que o arquivo depende, direta ou indiretamente. Só lê a declaração e
# o disco; nunca decide o que é importante.
# Uso: /caminho/do/modulo/scripts/cadeia.sh <arquivo>

arquivo="$1"
[[ -n "$arquivo" ]] || { echo "uso: $0 <arquivo>" >&2; exit 1; }
[[ "$arquivo" == /* ]] || arquivo="$(pwd)/$arquivo"
raiz=$(git -C "$(dirname "$arquivo")" rev-parse --show-toplevel 2>/dev/null) || exit 0

export HOST_PROJECT_DIR="$raiz"
LIB="$(cd "$(dirname "$0")/../.claude/hooks/lib" && pwd)"
source "$LIB/common.sh"
source "$LIB/convencao.sh"

artefato_cadeia "${arquivo#"$raiz"/}" "$raiz" | while read -r id caminho; do
  echo "$id $raiz/$caminho"
done
