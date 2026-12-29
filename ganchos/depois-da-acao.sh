#!/bin/bash
# depois-da-acao.sh -- momento: depois de cada ação da IA (qualquer
# ação). Cobre tudo que roda nesse momento: rastro de edição/leitura,
# log de preview, lembrete pós-merge, e o que a ação de terminal mudou
# fora da pasta de tarefa (peça 10). Cada dado da ação chega por
# entrada() e o tipo dela por $ACAO (lib/common.sh), pelo que o projeto
# declarou no bloco "chamada" (decisions/0066).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

# ===================================================================
# SECAO 1 -- rastro de edicao (pecas 2/4/6/7) -- so escrita e edicao.
# ===================================================================
if [[ "$ACAO" == "escrever" || "$ACAO" == "editar" ]]; then
(
FILE_PATH=$(normalize_path "$(entrada arquivo)")
CWD=$(normalize_path "$(entrada pasta-atual)")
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
# SECAO 2 -- rastro de leitura (peca 1/2/4) -- so leitura.
# ===================================================================
if [[ "$ACAO" == "ler" ]]; then
(
# Leitura feita por assistente nunca conta como leitura da sessao
# principal (decisions/0067) -- senao um verificador que le um
# documento deixaria a sessao principal "em dia" sem ela ter lido.
e_assistente && exit 0
FILE_PATH=$(normalize_path "$(entrada arquivo)")
CWD=$(normalize_path "$(entrada pasta-atual)")
FILE_PATH_REL="${FILE_PATH#$CWD/}"
OFFSET=$(entrada leitura-inicio)
LIMIT=$(entrada leitura-limite)
TRANSCRIPT=$(entrada registro-da-conversa)

if [[ -n "$FILE_PATH" ]]; then
  if [[ -n "$OFFSET" || -n "$LIMIT" ]]; then
    echo "$(date -u +%FT%TZ) $FILE_PATH (parcial: offset=${OFFSET:-0} limit=${LIMIT:-?})" >> "$PARTIAL_READ_LOG"
  else
    echo "$(date -u +%FT%TZ) $FILE_PATH" >> "$READ_LOG"
    synthesis_bump >/dev/null
    synthesis_set "leitura.$(path_key "$FILE_PATH")"
    leitura_registrar "$FILE_PATH"
    [[ "$FILE_PATH_REL" != "$FILE_PATH" ]] && leitura_registrar "$FILE_PATH_REL"
  fi
  # Artefato com fluxo=sim (peca 2): toda leitura pergunta se precisa
  # escrever ali -- lembrete, sem barrar nada (decisions/0073). Escopo
  # declarado em escopo-ignorado nunca casa artefato, entao nunca
  # pergunta.
  MATCH_FLUXO=$(artefato_casar_caminho "$FILE_PATH_REL")
  if [[ -n "$MATCH_FLUXO" ]]; then
    read -r ART_ID_FLUXO _ <<< "$MATCH_FLUXO"
    if [[ "$(convencao_campo "$(artefato_linha_por_id "$ART_ID_FLUXO")" "fluxo")" == "sim" ]]; then
      saida_aviso "depois-da-acao" "Você leu $FILE_PATH_REL (fluxo=sim). Precisa escrever aqui? Se sim, escreva agora; se não, diga por que na resposta."
    fi
  fi
fi

exit 0
)
fi

# ===================================================================
# SECAO 3 -- log de preview (peca 2, extensao comando=) e lembrete de
# pos-merge -- so terminal, cada um com auto-portao proprio.
# ===================================================================
if [[ "$ACAO" == "terminal" ]]; then
(
COMMAND=$(entrada comando)
EXIT_CODE=$(entrada codigo-de-saida)

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

echo "$(date -u +%FT%TZ) cmd=[$COMMAND] exit=[${EXIT_CODE:-desconhecido}]" >> "$PREVIEW_LOG"

exit 0
)

# Comando que marca um momento declarado (peca 5,
# tipo=exigido-apos-comando): grava a marca pra a resposta desta vez
# ser conferida no fim (fim-da-resposta-padroes.sh). So comando que
# terminou sem erro.
(
COMMAND=$(entrada comando)
EXIT_CODE=$(entrada codigo-de-saida)
[[ -n "$EXIT_CODE" && "$EXIT_CODE" != "0" ]] && exit 0
while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  apos_comando_marcar "$PADRAO_ID"
done < <(padroes_apos_comando_disparados "$COMMAND")
exit 0
)

(
COMMAND=$(entrada comando)
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")

PUSH_BATE=false
[[ -n "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq "\\bgit[[:space:]]+push\\b.*\\b${BRANCH_INTEGRACAO}\\b" && PUSH_BATE=true
if $PUSH_BATE || echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+merge\b'; then
  # Texto do lembrete sempre declarado pelo projeto (peca 11, momento
  # pos-merge); sem declaracao, nada a mostrar.
  TEXTO_LEMBRETE=$(lembretes_de "pos-merge" | tr '\n' ' ')
  if [[ -n "${TEXTO_LEMBRETE// /}" ]]; then
    saida_aviso "depois-da-acao" "$TEXTO_LEMBRETE"
  fi
fi

exit 0
)
fi

# ===================================================================
# SECAO 4 -- pasta de tarefa pelo efeito (peça 10, worktree:
# obrigatoria): arquivo fora de commit cujo conteúdo a ação de terminal
# mudou, nas pastas de trabalho do projeto fora da pasta de tarefa da
# sessão (retrato_mudancas, lib/convencao.sh). A ação já rodou: só a pessoa
# decide se desfaz ou mantém, então nenhuma ação passa até a próxima
# mensagem dela (MARCA_BLOQUEIO, decisions/0074). Por último, pra os
# registros acima valerem pra ação que rodou.
# ===================================================================
if [[ "$ACAO" == "terminal" ]]; then
(
MARCA_BLOQUEIO=sim
MUDOU=$(retrato_mudancas)
[[ -z "$MUDOU" ]] && exit 0
TOTAL_MUDOU=$(printf '%s\n' "$MUDOU" | wc -l)
LISTA_MUDOU=$(printf '%s\n' "$MUDOU" | head -n 20 | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')
[[ $TOTAL_MUDOU -gt 20 ]] && LISTA_MUDOU="$LISTA_MUDOU e mais $((TOTAL_MUDOU - 20))"
block_absoluto "$TRAVA_PASTA_DE_TAREFA" "o comando mudou arquivo do projeto $(pasta_de_tarefa_motivo). Arquivos que mudaram: $LISTA_MUDOU. A ação já rodou: só a pessoa decide se desfaz ou mantém essas mudanças. Sem exceção, não é autorizável."
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC
fi

exit 0
