#!/bin/bash
# stop_padroes_resposta.sh -- evento: Stop
#
# Padrões que o projeto hospedeiro declara sobre o texto final da
# resposta da IA (peça 5, superficie=resposta) -- por exemplo, nunca
# usar emoji (valor=@emoji), ou exigir repositório limpo quando a
# resposta anuncia entrega (tipo=exigido-se, gatilho=<palavras de
# entrega>, valor=@git-status-limpo). Fato puro, sem julgamento, sem
# segunda IA: só a mesma checagem de padrão usada em todo o módulo.
# Nenhuma palavra nem regra fixa aqui -- sem declaração, nada a checar.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

LAST_MSG=$(hook_last_assistant_message)
[[ -z "$LAST_MSG" ]] && exit 0
CONVENCAO_CWD=$(normalize_path "$(hook_cwd)")
export CONVENCAO_CWD

while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  padrao_aplicar "$PADRAO_ID" "$LAST_MSG" && continue
  PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
  PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
  [[ -z "$PADRAO_MOTIVO" ]] && PADRAO_MOTIVO="a resposta final viola o padrão '$PADRAO_ID', declarado no arquivo de instruções."
  if padrao_absoluto "$PADRAO_ID"; then
    block "padrão '$PADRAO_ID'" "$PADRAO_MOTIVO Sem exceção, não é autorizável."
  else
    block "padrão '$PADRAO_ID'" "$PADRAO_MOTIVO Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done < <(padrao_ids_por_superficie "resposta")

exit 0
