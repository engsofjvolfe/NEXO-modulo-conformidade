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

TOOL_NAME=$(hook_tool_name)

# ===================================================================
# SECAO 1 -- rastro de edicao (pecas 2/4/6/7) -- so Write/Edit.
# ===================================================================
if [[ "$TOOL_NAME" == "Write" || "$TOOL_NAME" == "Edit" ]]; then
(
FILE_PATH=$(normalize_path "$(hook_file_path)")
CWD=$(normalize_path "$(hook_cwd)")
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
# Leitura feita por assistente nunca conta como leitura da sessao
# principal (decisions/0067) -- senao um verificador que le um
# documento deixaria a sessao principal "em dia" sem ela ter lido.
[[ -n "$(hook_agent_id)" ]] && exit 0
FILE_PATH=$(normalize_path "$(hook_file_path)")
CWD=$(normalize_path "$(hook_cwd)")
FILE_PATH_REL="${FILE_PATH#$CWD/}"
OFFSET=$(hook_read_offset)
LIMIT=$(hook_read_limit)
TRANSCRIPT=$(hook_transcript_path)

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
COMMAND=$(hook_command)
EXIT_CODE=$(hook_exit_code)

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

echo "$(date -u +%FT%TZ) cmd=[$COMMAND] exit=[${EXIT_CODE:-desconhecido}]" >> "$PREVIEW_LOG"

exit 0
)

# Comando que marca um momento declarado (peca 5,
# tipo=exigido-apos-comando): grava a marca pra a resposta desta vez
# ser conferida no fim (stop_padroes_resposta.sh). So comando que
# terminou sem erro.
(
COMMAND=$(hook_command)
EXIT_CODE=$(hook_exit_code)
[[ -n "$EXIT_CODE" && "$EXIT_CODE" != "0" ]] && exit 0
while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  apos_comando_marcar "$PADRAO_ID"
done < <(padroes_apos_comando_disparados "$COMMAND")
exit 0
)

(
COMMAND=$(hook_command)
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")

PUSH_BATE=false
[[ -n "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq "\\bgit[[:space:]]+push\\b.*\\b${BRANCH_INTEGRACAO}\\b" && PUSH_BATE=true
if $PUSH_BATE || echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+merge\b'; then
  # Texto do lembrete sempre declarado pelo projeto (peca 11, momento
  # pos-merge); sem declaracao, nada a mostrar.
  TEXTO_LEMBRETE=$(lembretes_de "pos-merge" | tr '\n' ' ')
  if [[ -n "${TEXTO_LEMBRETE// /}" ]]; then
    jq -n --arg t "$TEXTO_LEMBRETE" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $t}}'
  fi
fi

exit 0
)
fi

exit 0
