#!/bin/bash
# fim-da-resposta-padroes.sh -- momento: a IA terminou uma resposta.
#
# Padrões que o projeto hospedeiro declara sobre o texto final da
# resposta da IA (peça 5, superficie=resposta) -- por exemplo, nunca
# usar emoji (valor=@emoji). Fato puro, sem julgamento, sem segunda IA:
# só a mesma checagem de padrão usada em todo o módulo. Nenhuma palavra
# nem regra fixa aqui -- sem declaração, nada a checar. Momento de
# entrega nunca é reconhecido por palavra da resposta: repositório limpo
# na entrega é conferido no comando que abre o PR (superficie=comando,
# decisions/0063).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

# Os padrões da resposta valem pra resposta à pessoa; a de um assistente
# do módulo (o juiz chamado pelo vigia do git, por exemplo) vai pra quem o
# chamou, na forma que ele espera.
[[ -n "$(assistente_do_modulo)" ]] && exit 0

LAST_MSG=$(entrada ultima-resposta)
[[ -z "$LAST_MSG" ]] && exit 0
CONVENCAO_CWD=$(normalize_path "$(entrada pasta-atual)")
export CONVENCAO_CWD

# Comando declarado rodou nesta resposta (tipo=exigido-apos-comando,
# marca gravada por depois-da-acao.sh): a resposta final precisa
# bater com valor= -- senao barra aqui, no fim da propria resposta.
while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
  if [[ -z "$PADRAO_LINHA" ]]; then apos_comando_limpar "$PADRAO_ID"; continue; fi
  VALOR=$(padrao_campo "$PADRAO_LINHA" "valor")
  OPCAO_I=""
  [[ "$(padrao_campo "$PADRAO_LINHA" "ignorar-maiusculas")" == "sim" ]] && OPCAO_I="-i"
  if padrao_valor_bate "$VALOR" "$LAST_MSG" "$OPCAO_I" || { ! padrao_absoluto "$PADRAO_ID" && trava_liberada "padrão '$PADRAO_ID'"; }; then
    apos_comando_limpar "$PADRAO_ID"
    continue
  fi
  PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
  [[ -z "$PADRAO_MOTIVO" ]] && PADRAO_MOTIVO="o comando que marca o momento '$PADRAO_ID' rodou nesta resposta, e ela não traz o que o arquivo de instruções exige nesse momento."
  if padrao_absoluto "$PADRAO_ID"; then
    bloquear nao "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "$PADRAO_MOTIVO Sem exceção, não é autorizável."
  else
    bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "$PADRAO_MOTIVO Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done < <(apos_comando_pendentes)

while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  padrao_aplicar "$PADRAO_ID" "$LAST_MSG" && continue
  PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
  PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
  [[ -z "$PADRAO_MOTIVO" ]] && PADRAO_MOTIVO="a resposta final viola o padrão '$PADRAO_ID', declarado no arquivo de instruções."
  if padrao_absoluto "$PADRAO_ID"; then
    bloquear nao "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "$PADRAO_MOTIVO Sem exceção, não é autorizável."
  else
    bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "$PADRAO_MOTIVO Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done < <(padrao_ids_por_superficie "resposta")

liberacoes_gastar
exit 0
