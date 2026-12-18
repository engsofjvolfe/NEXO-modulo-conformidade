#!/bin/bash
# Instalação completa deste projeto num projeto hospedeiro -- rodar UMA
# vez, de dentro da RAIZ do projeto hospedeiro (nunca de dentro da
# pasta deste projeto, que pode ter seu próprio repositório git
# separado -- usar `git rev-parse --show-toplevel` pra descobrir a
# raiz foi tentado e descartado por esse motivo: acharia a raiz DESTE
# projeto, nunca a do hospedeiro por fora). Apontar pro script já
# copiado, em qualquer lugar dentro do projeto (ver ../COMO-USAR.md --
# o caminho é escolha livre de quem instala, nunca fixo), por exemplo:
#   ./caminho/onde/copiei/scripts/instalar.sh
# Depois desta única execução, tudo mais fica automático:
# session_start_sync_modulo.sh (evento SessionStart) mantém a raiz do
# projeto sincronizada sozinho, toda sessão nova, sem exigir rodar
# nada de novo -- ele descobre onde esta pasta está lendo o marcador
# que este script escreve abaixo (${MARCADOR_CAMINHO}).
#
# Cópia simples (cp), nunca atalho de pasta (link/junction) -- ver
# decisions/0038: a versão anterior criava atalho de pasta pra
# .claude/hooks/.claude/agents, mas só sabia fazer isso no Windows
# (junction via PowerShell); em Linux/Mac isso nunca foi automatizado.
# Cópia funciona em qualquer sistema, sem privilégio especial nenhum --
# o preço é que uma mudança feita direto na cópia da raiz (em vez de na
# pasta deste projeto) não se propaga sozinha; sempre editar a pasta
# deste projeto, nunca a cópia.

set -e

RAIZ_DIR="$(pwd)"
MODULO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MARCADOR_CAMINHO="${RAIZ_DIR}/.claude/conformidade-caminho"
CAMINHO_RELATIVO="${MODULO_DIR#"$RAIZ_DIR"/}"

if [[ "$CAMINHO_RELATIVO" == "$MODULO_DIR" ]]; then
  echo "Erro: rode este comando de dentro da RAIZ do projeto hospedeiro" >&2
  echo "(diretório atual: $RAIZ_DIR), apontando pro script, não de dentro" >&2
  echo "da pasta deste projeto. Exemplo: ./caminho/pra/pasta/scripts/instalar.sh" >&2
  exit 1
fi

echo "Instalando a partir de: $MODULO_DIR"
echo "Raiz do projeto hospedeiro (detectada via git): $RAIZ_DIR"
echo "Caminho relativo registrado: $CAMINHO_RELATIVO"

mkdir -p "$(dirname "$MARCADOR_CAMINHO")"
printf '%s' "$CAMINHO_RELATIVO" > "$MARCADOR_CAMINHO"

echo "Copiando .claude/hooks (sem a pasta 'state', exclusiva deste projeto hospedeiro)..."
HOOKS_ORIGEM="${MODULO_DIR}/.claude/hooks"
HOOKS_DESTINO="${RAIZ_DIR}/.claude/hooks"
if [[ -d "$HOOKS_ORIGEM" ]]; then
  mkdir -p "$HOOKS_DESTINO"
  for item in "$HOOKS_ORIGEM"/*; do
    nome=$(basename "$item")
    [[ "$nome" == "state" ]] && continue
    cp -r "$item" "$HOOKS_DESTINO"/
  done
fi

echo "Copiando o restante (.claude/agents, settings.json, skills, .github, .vale, scripts)..."
for rel in \
  ".claude/agents" \
  ".claude/settings.json" \
  ".claude/skills/revisar-pr" \
  ".github/pull_request_template.md" \
  ".vale.ini" \
  ".vale/styles" \
  "scripts/hooks" \
  "scripts/instalar-hooks.sh" \
  "scripts/instalar.sh" \
  "scripts/README.md"
do
  origem="${MODULO_DIR}/${rel}"
  destino="${RAIZ_DIR}/${rel}"
  [[ -e "$origem" ]] || continue
  mkdir -p "$(dirname "$destino")"
  if [[ -d "$origem" ]]; then
    mkdir -p "$destino"
    cp -r "$origem"/. "$destino"/
  else
    cp "$origem" "$destino"
  fi
done
echo "  feito -- session_start_sync_modulo.sh mantém isso em dia sozinho depois daqui."

echo "Ligando os vigias nativos do git (core.hooksPath)..."
git -C "$RAIZ_DIR" config core.hooksPath scripts/hooks

echo ""
echo "Instalação completa. Abra (ou reabra) uma sessão do Claude Code na raiz de $RAIZ_DIR."
