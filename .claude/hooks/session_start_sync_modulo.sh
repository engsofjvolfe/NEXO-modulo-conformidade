#!/bin/bash
# session_start_sync_modulo.sh -- evento: SessionStart, matcher:
# startup|resume|clear (todo início de sessão que carrega configuração
# do zero -- nunca "compact", que não recarrega ganchos)
#
# .claude/hooks/ e .claude/agents/, na raiz do projeto hospedeiro, eram
# atalho de pasta (link/junction) pro clone deste projeto -- decisão
# revista (ver decisions/0038): o instalador só sabia criar esse
# atalho no Windows (PowerShell/junction); em Linux/Mac isso nunca foi
# automatizado, deixando as duas pastas desatualizadas em qualquer
# projeto hospedeiro rodando nesses sistemas. Em vez de atalho, as duas
# pastas entram na mesma lista de cópia abaixo que todo o resto já usa
# -- cada uma delas (exceto `state/`, exclusiva de cada projeto
# hospedeiro, nunca copiada por cima) é copiada por cima da raiz,
# sempre no início de sessão -- único momento em que uma mudança de
# gancho pode de fato passar a valer (ver pitfalls.md, configuração de
# ganchos não recarrega na mesma sessão) -- nunca exigindo lembrar de
# copiar à mão, nem privilégio especial de nenhum sistema operacional.
# Ver decisions/0034 e decisions/0036 (localização livre, não mais
# caminho fixo -- lida do marcador escrito por scripts/instalar.sh).

source "$(dirname "$0")/lib/common.sh"
read_input

MARCADOR_CAMINHO="${CLAUDE_PROJECT_DIR}/.claude/conformidade-caminho"
[[ -f "$MARCADOR_CAMINHO" ]] || exit 0
CAMINHO_RELATIVO=$(cat "$MARCADOR_CAMINHO" 2>/dev/null)
[[ -n "$CAMINHO_RELATIVO" ]] || exit 0
MODULO_DIR="${CLAUDE_PROJECT_DIR}/${CAMINHO_RELATIVO}"
[[ -d "$MODULO_DIR" ]] || exit 0

# .claude/hooks tem tratamento próprio, antes do resto -- cópia item a
# item, pulando "state" (estado de execução exclusivo de CADA projeto
# hospedeiro, nunca o mesmo conteúdo do módulo; copiar por cima
# destruiria registro real de sessão). .claude/agents não tem esse
# problema (nenhum estado próprio dentro dela), segue o mesmo laço
# genérico do resto, abaixo.
HOOKS_ORIGEM="${MODULO_DIR}/.claude/hooks"
HOOKS_DESTINO="${CLAUDE_PROJECT_DIR}/.claude/hooks"
if [[ -d "$HOOKS_ORIGEM" ]]; then
  mkdir -p "$HOOKS_DESTINO"
  for item in "$HOOKS_ORIGEM"/*; do
    nome=$(basename "$item")
    [[ "$nome" == "state" ]] && continue
    cp -r "$item" "$HOOKS_DESTINO"/ 2>/dev/null
  done
fi

SYNC_TARGETS=(
  ".claude/agents"
  ".claude/settings.json"
  ".claude/skills/revisar-pr"
  ".github/pull_request_template.md"
  ".vale.ini"
  ".vale/styles"
  "scripts/hooks"
  "scripts/instalar-hooks.sh"
  "scripts/instalar.sh"
  "scripts/README.md"
)

for rel in "${SYNC_TARGETS[@]}"; do
  origem="${MODULO_DIR}/${rel}"
  destino="${CLAUDE_PROJECT_DIR}/${rel}"
  [[ -e "$origem" ]] || continue

  if [[ -d "$origem" ]]; then
    mkdir -p "$destino"
    cp -r "$origem"/. "$destino"/ 2>/dev/null
  else
    mkdir -p "$(dirname "$destino")"
    if ! cmp -s "$origem" "$destino" 2>/dev/null; then
      cp "$origem" "$destino"
      echo "$(date -u +%FT%TZ) [sync-modulo] ${rel} sincronizado a partir do módulo" >> "${STATE_DIR}/overrides.log"
    fi
  fi
done

exit 0
