#!/bin/bash
# Liga este módulo a um projeto hospedeiro -- rodar UMA vez, de dentro
# da RAIZ do projeto hospedeiro, apontando pro script na pasta do
# módulo, onde quer que ela esteja, por exemplo:
#   /caminho/do/modulo/scripts/instalar.sh
#
# O projeto chama o módulo; nada do módulo é copiado pra dentro do
# projeto (decisions/0066). Este script só escreve a configuração do
# lado do projeto:
#   - .claude/conformidade-caminho: onde o módulo está, relativo à raiz
#     do projeto (decisions/0036);
#   - .claude/settings.json: os ganchos do módulo chamados direto da
#     pasta dele, sem nenhum gancho de julgamento (julgamento é regra de
#     cada projeto) -- só se o projeto ainda não tiver o arquivo;
#   - .claude/settings.local.json: a pasta do módulo em
#     permissions.additionalDirectories, pro Claude Code carregar dali
#     os assistentes de revisão e o comando /revisar-pr;
#   - core.hooksPath do git apontando pros vigias nativos do módulo.
# O arquivo de declaração (.claude/instrucoes-caminho e o arquivo que
# ele aponta) é sempre escrito pelo próprio projeto -- ver COMO-USAR.md.

set -e

RAIZ_DIR="$(pwd)"
MODULO_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [[ "$RAIZ_DIR" == "$MODULO_DIR" || "$RAIZ_DIR" == "$MODULO_DIR"/* ]]; then
  echo "Erro: rode este comando da RAIZ do projeto hospedeiro, nunca de dentro" >&2
  echo "da pasta do módulo. Exemplo: /caminho/do/modulo/scripts/instalar.sh" >&2
  exit 1
fi
command -v jq >/dev/null 2>&1 || { echo "Erro: jq não está instalado (ver COMO-USAR.md, Pré-requisito)." >&2; exit 1; }

CAMINHO_RELATIVO=$(realpath --relative-to="$RAIZ_DIR" "$MODULO_DIR" 2>/dev/null \
  || python3 -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$MODULO_DIR" "$RAIZ_DIR")

export HOST_PROJECT_DIR="$RAIZ_DIR"
source "${MODULO_DIR}/.claude/hooks/lib/common.sh"

echo "Módulo: $MODULO_DIR"
echo "Projeto: $RAIZ_DIR"

mkdir -p "${RAIZ_DIR}/.claude"
printf '%s' "$CAMINHO_RELATIVO" > "${RAIZ_DIR}/.claude/conformidade-caminho"
echo "  .claude/conformidade-caminho -> $CAMINHO_RELATIVO"

SETTINGS="${RAIZ_DIR}/.claude/settings.json"
if [[ -f "$SETTINGS" ]]; then
  echo "  .claude/settings.json já existe -- não mexido (configuração do projeto)."
else
  settings_do_projeto "${MODULO_DIR}/.claude/settings.json" "$MODULO_DIR" > "$SETTINGS"
  echo "  .claude/settings.json criado, chamando os ganchos do módulo."
fi

LOCAL="${RAIZ_DIR}/.claude/settings.local.json"
[[ -f "$LOCAL" ]] || echo '{}' > "$LOCAL"
jq --arg d "$MODULO_DIR" '.permissions.additionalDirectories = ((.permissions.additionalDirectories // []) + [$d] | unique)' "$LOCAL" > "${LOCAL}.novo"
mv "${LOCAL}.novo" "$LOCAL"
echo "  .claude/settings.local.json: módulo em permissions.additionalDirectories."

git -C "$RAIZ_DIR" config core.hooksPath "${MODULO_DIR}/scripts/hooks"
echo "  git core.hooksPath -> ${MODULO_DIR}/scripts/hooks"

echo ""
echo "Falta, uma vez só (exigência do Claude Code pra carregar os assistentes do módulo):"
echo "  1. Abra o Claude Code na pasta do módulo e aceite a confiança na pasta."
echo "  2. Abra o Claude Code na raiz do projeto; se pedir confiança, aceite e reabra."
