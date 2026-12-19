#!/bin/bash
# post_read_track.sh -- evento: PostToolUse, matcher: Read
#
# Em vez de vasculhar o arquivo de transcript inteiro atrás de "Read"
# perto de um caminho, este hook grava um registro limpo, próprio,
# toda vez que a ferramenta Read é usada de verdade. As checagens de
# leitura obrigatória e de "reler antes de editar" passam a consultar
# este arquivo, não o transcript bruto.

source "$(dirname "$0")/lib/common.sh"
read_input

FILE_PATH=$(normalize_path "$(field '.tool_input.file_path')")
CWD=$(normalize_path "$(field '.cwd')")
FILE_PATH_REL="${FILE_PATH#$CWD/}"
OFFSET=$(field '.tool_input.offset')
LIMIT=$(field '.tool_input.limit')
TRANSCRIPT=$(field '.transcript_path')

# Todo documento deve ser lido na íntegra, sem ferramenta de resumo,
# sem corte, sem exceção -- vale pra qualquer documento do projeto
# hospedeiro ou deste módulo, não só a lista dos obrigatórios. Um Read
# com offset/limit é leitura parcial, de propósito -- não conta como
# "lido" pras checagens de leitura obrigatória nem de "reler antes de
# editar". Vai pro log separado (rastro, não apaga o pedido), nunca no
# read-log.txt principal, que as checagens conferem.
if [[ -n "$FILE_PATH" ]]; then
  if [[ -n "$OFFSET" || -n "$LIMIT" ]]; then
    echo "$(date -u +%FT%TZ) $FILE_PATH (parcial: offset=${OFFSET:-0} limit=${LIMIT:-?})" >> "$PARTIAL_READ_LOG"
  else
    echo "$(date -u +%FT%TZ) $FILE_PATH" >> "$READ_LOG"
    # Ficha (síntese, lib/common.sh): anda o relógio e marca esta
    # leitura como confirmada agora -- pela chave de caminho completo
    # (via path_key, lib/common.sh), nunca por basename sozinho. A
    # chave por basename foi removida -- era a causa raiz confirmada
    # do vazamento de frescor entre instâncias (dois arquivos com o
    # mesmo nome, em pastas diferentes do mesmo projeto hospedeiro,
    # contavam a leitura de um como se fosse a do outro).
    #
    # Duas formas de "caminho completo" sobrevivem, registradas juntas
    # -- nenhuma delas é basename: o caminho absoluto (FILE_PATH, como
    # a ferramenta Read de fato reportou), que é o mesmo formato que
    # pre_edit_safety.sh usa pra conferir a releitura do PRÓPRIO
    # arquivo sendo editado (item 1); e o caminho relativo à raiz do
    # projeto/worktree (FILE_PATH_REL), que é o formato usado pelos
    # templates de artefato (peça 2, lib/convencao.sh) -- sem esta
    # segunda chave, artefato_pai_nao_fresco nunca encontraria a
    # leitura de um documento-pai resolvido por template (ex.:
    # concept.md de um módulo), por mais fresca que ela estivesse.
    #
    # Duas medidas de frescor gravadas juntas: por número de ações
    # (synthesis_set) e por tokens estimados de conversa
    # (synthesis_set_bytes, ver decisions/0023) -- a segunda é a que
    # decide se uma leitura parcial subsequente do mesmo arquivo é
    # permitida, e não é opcional: sem este registro, nenhuma leitura
    # parcial nunca encontraria uma leitura completa fresca.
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
