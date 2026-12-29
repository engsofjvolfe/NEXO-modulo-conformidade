#!/bin/bash
# Consultas de leitura à declaração do projeto e ao git da tarefa, pros
# assistentes (assistentes/*.md) -- nenhuma delas muda arquivo do
# projeto, exceto registrar-revisao, que só acrescenta uma linha ao
# diário de revisão de PR na pasta de estado. Rodar de dentro da pasta
# de trabalho da tarefa (instrucoes roda de qualquer pasta).
# Uso: /caminho/do/modulo/scripts/consulta.sh <consulta>
#   instrucoes <nome>      instruções de um assistente (assistentes/<nome>.md),
#                          com a pasta do módulo na primeira linha
#   branch-de-integracao   branch de integração da tarefa (vazio = perguntar)
#   arquivos-da-tarefa     todo arquivo que a tarefa mexeu, em commit ou não
#   artefatos              linhas "artefato:" declaradas
#   sincronias             linhas "sincronia:" declaradas
#   portoes                linhas "portao:" declaradas
#   padroes                linhas "padrao:" declaradas
#   declaracao             caminho do arquivo de declaração do projeto
#   estado                 caminho da pasta de estado do projeto
#   julgamentos <momento> [arquivo]  perguntas de julgamento declaradas
#                          pro momento (edicao, commit, resposta) e arquivo
#   inicio-da-tarefa       commit onde a tarefa começou (vazio = sem tarefa)
#   campos                 onde cada dado fica na entrada que a ferramenta
#                          de IA entrega (bloco chamada)
#   formato-do-julgamento  como o juiz responde aprovado e bloqueado
#   registrar-revisao      registra que a revisão de PR rodou agora

LIB="$(cd "$(dirname "$0")/../ganchos/lib" && pwd)"
source "$LIB/common.sh"
source "$LIB/convencao.sh"

# Instruções de um assistente: só um arquivo do módulo, sem projeto nem
# git (decisions/0072).
if [[ "$1" == "instrucoes" ]]; then
  if ! ARQ=$(assistente_arquivo "$2"); then
    echo "assistente desconhecido: '$2'. Assistentes:" >&2
    assistentes_nomes | sed 's/^/  /' >&2
    exit 1
  fi
  echo "módulo: $(modulo_dir)"
  echo
  cat "$ARQ"
  exit 0
fi

AQUI=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "fora de um repositório git" >&2; exit 1; }
iniciar_pelo_git "$AQUI"

pasta_de_estado() {
  chamada_carregar
  local rel
  rel=$(chamada_estado)
  [[ -n "$rel" ]] && resolve_path_string "$HOST_PROJECT_DIR" "$rel"
}

case "$1" in
  branch-de-integracao) branch_integracao_da_tarefa "$AQUI" ;;
  arquivos-da-tarefa) tarefa_arquivos_alterados "$AQUI" ;;
  artefatos) artefatos_linhas ;;
  sincronias) sincronias_linhas ;;
  portoes) portoes_linhas ;;
  padroes) padroes_linhas ;;
  declaracao) instructions_file_path ;;
  julgamentos)
    REL=""
    if [[ -n "$3" ]]; then
      ALVO="$3"; [[ "$ALVO" == /* ]] || ALVO="$(pwd)/$ALVO"
      REL="${ALVO#"$AQUI"/}"
    fi
    julgamentos_para "$2" "$REL"
    ;;
  inicio-da-tarefa) tarefa_inicio "$AQUI" ;;
  campos)
    chamada_carregar
    for n in "${!CHAMADA_CAMPO[@]}"; do echo "$n: ${CHAMADA_CAMPO[$n]}"; done | sort
    ;;
  formato-do-julgamento)
    chamada_carregar
    if [[ -n "${CHAMADA_SAIDA[julgamento-aprovado]}" ]]; then
      echo "aprovado: $(jq -cn --arg texto "" "${CHAMADA_SAIDA[julgamento-aprovado]}")"
    else
      echo "aprovado: aprovado"
    fi
    if [[ -n "${CHAMADA_SAIDA[julgamento-bloqueado]}" ]]; then
      echo "bloqueado: $(jq -cn --arg texto "<motivo>" "${CHAMADA_SAIDA[julgamento-bloqueado]}")"
    else
      echo "bloqueado: bloqueado: <motivo>"
    fi
    ;;
  estado) pasta_de_estado ;;
  registrar-revisao)
    ESTADO=$(pasta_de_estado)
    [[ -z "$ESTADO" ]] && { echo "pasta de estado não declarada (bloco chamada, linha estado:)" >&2; exit 1; }
    mkdir -p "$ESTADO"
    echo "$(date -u +%FT%TZ) revisao-de-pr executada" >> "${ESTADO}/pr-review-log.txt"
    ;;
  *) sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
