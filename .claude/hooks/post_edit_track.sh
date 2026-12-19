#!/bin/bash
# post_edit_track.sh -- evento: PostToolUse, filtro: Write|Edit
#
# Toda vez que um arquivo é escrito ou editado, guarda uma linha
# "hora + caminho" no log de ordem de edição. Um git diff sozinho só
# mostra o resultado final, nunca a ordem em que as coisas foram
# tocadas -- este log guarda essa ordem de verdade.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

FILE_PATH=$(normalize_path "$(field '.tool_input.file_path')")
CWD=$(normalize_path "$(field '.cwd')")
FILE_PATH_REL="${FILE_PATH#$CWD/}"

if [[ -n "$FILE_PATH" ]]; then
  # Diário (EDIT_LOG): caminho relativo, não absoluto -- a mesma forma
  # que todo template de artefato (peça 2, lib/convencao.sh) espera.
  # artefato_ultimo_violacoes_em_log (peça 4, chamada por
  # pre_commit_hygiene.sh) relê este log linha a linha e resolve cada
  # entrada via artefato_casar_caminho -- só funciona de verdade se o
  # caminho gravado aqui for o mesmo formato (relativo) que os
  # templates declaram.
  echo "$(date -u +%FT%TZ) $FILE_PATH_REL" >> "$EDIT_LOG"

  # Ficha (síntese, lib/common.sh): além do diário completo acima,
  # marca duas chaves -- nenhuma delas conhece nome de pasta, de
  # documento ou de etapa, ao contrário do mapeamento fixo que existia
  # aqui antes. A chave crua, por caminho (edicao.<path_key>), serve à
  # peça 6 (sincronia, alvo fixo, sem escopo). A chave por escopo
  # (edicao.<escopo>.<id>), só gravada quando o caminho bate com um
  # artefato declarado no arquivo de instruções do projeto hospedeiro
  # (peça 2), serve às peças 3/4/7 (dependem de escopo).
  synthesis_bump >/dev/null
  synthesis_set "edicao.$(path_key "$FILE_PATH_REL")"
  MATCH=$(artefato_casar_caminho "$FILE_PATH_REL")
  if [[ -n "$MATCH" ]]; then
    read -r ID ESCOPO <<< "$MATCH"
    synthesis_set "edicao.${ESCOPO}.${ID}"
  fi
fi

exit 0
