#!/bin/bash
# dispatch_posttooluse.sh -- evento: PostToolUse, matcher: "*"
#
# UNICO arquivo deste modulo que fala com o Claude Code (ou qualquer
# outra ferramenta equivalente) para o momento PostToolUse -- cobre
# tudo que hoje dispara neste evento (rastro de edicao/leitura, log de
# preview, lembrete pos-merge). Nenhuma peca (lib/convencao.sh) sabe
# que isto existe.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

TOOL_NAME=$(field '.tool_name')

# ===================================================================
# SECAO 1 -- rastro de edicao (pecas 2/4/6/7) -- so Write/Edit.
# ===================================================================
if [[ "$TOOL_NAME" == "Write" || "$TOOL_NAME" == "Edit" ]]; then
(
FILE_PATH=$(normalize_path "$(field '.tool_input.file_path')")
CWD=$(normalize_path "$(field '.cwd')")
FILE_PATH_REL="${FILE_PATH#$CWD/}"

if [[ -n "$FILE_PATH" ]]; then
  echo "$(date -u +%FT%TZ) $FILE_PATH_REL" >> "$EDIT_LOG"

  synthesis_bump >/dev/null
  synthesis_set "edicao.$(path_key "$FILE_PATH_REL")"
  MATCH=$(artefato_casar_caminho "$FILE_PATH_REL")
  if [[ -n "$MATCH" ]]; then
    read -r ID ESCOPO <<< "$MATCH"
    synthesis_set "edicao.${ESCOPO}.${ID}"
  fi
fi

exit 0
)
fi

# ===================================================================
# SECAO 2 -- rastro de leitura (peca 1/2/4) -- so Read.
# ===================================================================
if [[ "$TOOL_NAME" == "Read" ]]; then
(
FILE_PATH=$(normalize_path "$(field '.tool_input.file_path')")
CWD=$(normalize_path "$(field '.cwd')")
FILE_PATH_REL="${FILE_PATH#$CWD/}"
OFFSET=$(field '.tool_input.offset')
LIMIT=$(field '.tool_input.limit')
TRANSCRIPT=$(field '.transcript_path')

if [[ -n "$FILE_PATH" ]]; then
  if [[ -n "$OFFSET" || -n "$LIMIT" ]]; then
    echo "$(date -u +%FT%TZ) $FILE_PATH (parcial: offset=${OFFSET:-0} limit=${LIMIT:-?})" >> "$PARTIAL_READ_LOG"
  else
    echo "$(date -u +%FT%TZ) $FILE_PATH" >> "$READ_LOG"
    synthesis_bump >/dev/null
    synthesis_set "leitura.$(path_key "$FILE_PATH")"
    BYTES_AGORA=$(transcript_chars "$TRANSCRIPT")
    synthesis_set_bytes "leitura_bytes.$(path_key "$FILE_PATH")" "$BYTES_AGORA"
    if [[ "$FILE_PATH_REL" != "$FILE_PATH" ]]; then
      synthesis_set_bytes "leitura_bytes.$(path_key "$FILE_PATH_REL")" "$BYTES_AGORA"
    fi
  fi
fi

exit 0
)
fi

# ===================================================================
# SECAO 3 -- log de preview (peca 2, extensao comando=) e lembrete de
# pos-merge -- so Bash, cada um com auto-portao proprio.
# ===================================================================
if [[ "$TOOL_NAME" == "Bash" ]]; then
(
COMMAND=$(field '.tool_input.command')
EXIT_CODE=$(field '.tool_response.exit_code')

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

echo "$(date -u +%FT%TZ) cmd=[$COMMAND] exit=[${EXIT_CODE:-desconhecido}]" >> "$PREVIEW_LOG"

exit 0
)

(
COMMAND=$(field '.tool_input.command')
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")

PUSH_BATE=false
[[ -n "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq "\\bgit[[:space:]]+push\\b.*\\b${BRANCH_INTEGRACAO}\\b" && PUSH_BATE=true
if $PUSH_BATE || echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+merge\b'; then
  jq -n --arg branch "${BRANCH_INTEGRACAO:-a branch de integracao}" '{
    hookSpecificOutput: {
      hookEventName: "PostToolUse",
      additionalContext: ("Lembrete do arquivo de instrucoes do projeto (secao sobre o que acontece depois de mesclar): manter esta pasta sempre puxada com git pull origin " + $branch + " depois de um merge -- nunca presumir que ja esta atualizada, e mesclar nela nao coloca nada no ar sozinho.")
    }
  }'
fi

exit 0
)
fi

exit 0
