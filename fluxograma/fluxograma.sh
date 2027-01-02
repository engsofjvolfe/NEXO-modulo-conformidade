#!/bin/bash
# fluxograma.sh -- peça 17 do módulo de conformidade: o fluxograma do
# projeto conduz a IA caixa a caixa (decisions/0091). O projeto liga este
# script à ferramenta de IA em cada momento, com FLUXOGRAMA_REGRAS (o
# arquivo de regras com o bloco "conformidade-fluxograma") e a entrada da
# ferramenta na entrada padrão. Barrar: código de saída 2, motivo na saída
# de erro. Aviso pra IA: saída padrão, no formato de "saida:".
#
# Uso: fluxograma.sh <momento>
#   antes-da-acao | depois-da-acao | mensagem-da-pessoa | fim-da-resposta
#   conversa-resumida | linha-de-status
#   estado [<arquivo de regras>]   o fluxograma da branch da pasta atual
#   vocabulario                    as ações e verificações, com o alvo de cada

source "$(dirname "${BASH_SOURCE[0]}")/nucleo.sh"
fx_carregar_vocabulario

# --- Momentos ----------------------------------------------------------

fx_momento_antes_da_acao() {
  local tipo valor protegido="" fora="" adiante="" i ids="" so_pessoa=true
  fx_so_consulta && exit 0
  fx_avancar
  if [[ -s "$FX_SDIR/espera" ]]; then
    fx_erro "o fluxograma espera a pessoa ($(cat "$FX_SDIR/espera")): nenhuma ação passa até a próxima mensagem dela."
    exit "$FX_BARRA"
  fi
  if fx_e_a_acao liberada; then
    cp "$FX_SDIR/liberada" "$FX_SDIR/em-uso"
    : > "$FX_SDIR/liberada"
    fx_registrar liberacao "" "$(fx_elementos_texto)"
    exit 0
  fi
  while IFS=$'\t' read -r -d '' tipo valor; do
    [[ -z "$tipo" ]] && continue
    fx_classificar "$tipo" "$valor"
    case "$FX_CLASSE" in
      protegido) protegido+="${protegido:+; }$(fx_elemento_texto "$tipo" "$valor")" ;;
      adiante) adiante+="${adiante:+; }$(fx_elemento_texto "$tipo" "$valor") (da caixa '${FX_IDS[FX_DONO]}')" ;;
      fora) fora+="${fora:+; }$(fx_elemento_texto "$tipo" "$valor")" ;;
    esac
  done < <(fx_elementos)
  [[ -n "$protegido" ]] && fx_barrar pessoa "$FX_FORA" "$protegido" \
    "$protegido: é o arquivo de regras ou a pasta de estado do fluxograma, barrados sempre -- só a pessoa decide." nao
  [[ -n "$fora" ]] && fx_barrar pessoa "$FX_FORA" "$fora" \
    "$fora: $FX_FORA, nenhuma caixa declara. Só a pessoa libera esta ação, uma vez: $FX_FRASE_LIBERAR <motivo>."
  [[ -z "$adiante" ]] && exit 0
  fx_atuais
  for i in "${FX_ATUAIS[@]}"; do
    fx_conferir_caixa "$i"
    $FX_FALTA_SO_PESSOA || so_pessoa=false
    ids+="${ids:+ }${FX_IDS[i]}"
  done
  $so_pessoa && fx_barrar pessoa "$ids" "$adiante" \
    "$adiante, e a caixa atual espera a confirmação da pessoa: $(fx_atuais_texto). Pergunte à pessoa e pare; ela confirma com $FX_FRASE_CONFIRMAR <caixa>."
  fx_barrar ia "$ids" "$adiante" \
    "$adiante, e a caixa atual é $(fx_atuais_texto). Faça o que falta; se achar que uma caixa atual não se aplica, pare e explique o motivo à pessoa -- só ela decide: $FX_FRASE_PULAR <caixa> pula a caixa; $FX_FRASE_LIBERAR <motivo> libera só esta ação."
}

fx_momento_depois_da_acao() {
  local ec=0
  if [[ "$FX_TIPO" == ler && -z "$FX_ASSISTENTE" && -z "$(fx_entrada leitura-inicio)$(fx_entrada leitura-limite)" ]]; then
    fx_guardar_leitura "$(fx_caminho_do_arquivo)"
  fi
  [[ "$FX_TIPO" == terminal && -n "$FX_COMANDO" ]] && fx_guardar_comando "$FX_COMANDO" "$(fx_entrada codigo-de-saida)"
  fx_conferir_efeito || ec=$?
  fx_avancar
  [[ "$(fx_posicao_curta)" != "$(cat "$FX_SDIR/avisada" 2>/dev/null)" ]] && fx_avisar_posicao "$MOMENTO"
  exit $ec
}

# Cada frase, na ordem da mensagem, vale contra as caixas como ficaram
# depois da anterior; cada uma dá um aviso pra IA.
fx_momento_mensagem_da_pessoa() {
  local msg frase texto
  msg=$(fx_entrada mensagem-da-pessoa)
  [[ -z "$msg" ]] && exit 0
  : > "$FX_SDIR/espera"
  : > "$FX_SDIR/liberada"
  fx_sair_do_andamento_terminado
  fx_avancar
  FX_AVISO=""
  while IFS=$'\t' read -r frase texto; do
    case "$frase" in
      meio) fx_aviso "A frase $texto no meio de uma linha não vale: só no começo de uma linha. Conte isso à pessoa." ;;
      "$FX_FRASE_PULAR") fx_frase_pular "${texto%% *}" ;;
      "$FX_FRASE_CONFIRMAR") fx_frase_confirmar "${texto%% *}" ;;
      "$FX_FRASE_LIBERAR") fx_frase_liberar "$texto" ;;
    esac
    fx_avancar
  done < <(fx_frases_da_mensagem "$msg")
  fx_avisar_posicao "$MOMENTO" "$FX_AVISO"
  exit 0
}

fx_aviso() { FX_AVISO+="$1 "; }

fx_frase_pular() {
  if fx_indice "$1" && fx_disponivel "$FX_INDICE"; then
    fx_resolver "$FX_INDICE" pulada "pulada pela pessoa"
    fx_aviso "Caixa '$1' pulada pela pessoa."
  else
    fx_aviso "A frase $FX_FRASE_PULAR $1 não vale: '$1' não é uma caixa atual. Conte isso à pessoa."
  fi
}

fx_frase_confirmar() {
  if fx_indice "$1" && fx_disponivel "$FX_INDICE" && [[ -n "${FX_PERGUNTA[FX_INDICE]}" ]]; then
    fx_confirmada "$1" || printf '%s\n' "$1" >> "$FX_BDIR/confirmadas"
    fx_registrar confirmacao "$1" "confirmada pela pessoa"
    fx_aviso "Caixa '$1' confirmada pela pessoa."
  else
    fx_aviso "A frase $FX_FRASE_CONFIRMAR $1 não vale: '$1' não é uma caixa atual com pergunta. Conte isso à pessoa."
  fi
}

fx_frase_liberar() {
  local pendente
  pendente=$(cat "$FX_SDIR/pendente" 2>/dev/null)
  if ! fx_motivo_real "$1"; then
    fx_aviso "A frase $FX_FRASE_LIBERAR não vale sem um motivo de verdade. Conte isso à pessoa."
  elif [[ -z "$pendente" ]]; then
    fx_aviso "Nenhuma ação barrada pelo fluxograma pra liberar."
  else
    cut -f1 <<< "$pendente" > "$FX_SDIR/liberada"
    : > "$FX_SDIR/pendente"
    fx_registrar liberacao "" "$(cut -f2 <<< "$pendente") -- $1"
    fx_aviso "Liberada, uma vez, a ação que o fluxograma barrou: $(cut -f2 <<< "$pendente")."
  fi
}

fx_momento_fim_da_resposta() {
  local ec=0 faltam
  [[ -n "$FX_ASSISTENTE" ]] && exit 0
  fx_conferir_efeito fim || ec=$?
  fx_avancar
  (( ec != 0 )) && exit $ec
  faltam=$(fx_linhas_que_faltam "$(fx_entrada ultima-resposta)")
  [[ -z "$faltam" ]] && exit 0
  fx_erro "a resposta precisa mostrar à pessoa o resultado dos portões desta vez. Escreva, literais, estas linhas:"
  printf '%s\n' "$faltam" >&2
  exit "$FX_BARRA"
}

fx_momento_conversa_resumida() {
  fx_esquecer_leituras
  fx_avisar_posicao "$MOMENTO"
  exit 0
}

fx_momento_linha_de_status() {
  local posicao
  posicao=$(fx_posicao_curta)
  printf 'fluxograma: %s\n' "${posicao:-todas as caixas passaram}"
  exit 0
}

# --- Consultas ---------------------------------------------------------

fx_consulta_vocabulario() {
  local pasta nome
  for pasta in $FX_PASTAS_VOCABULARIO; do
    printf '%s:\n' "$pasta"
    while IFS= read -r nome; do
      printf '  %s\n' "$nome"
      fx_descricao "$FX_DIR/$pasta/$nome.sh" | sed 's/^/      /'
      fx_sem_alvo "$pasta" "$nome" && printf '      Não leva alvo.\n'
    done < <(fx_unidades "$pasta")
  done
}

fx_consulta_estado() {
  local i marca
  FX_ENTRADA=""; FX_PASTA="$PWD"; FX_SESSAO=""
  fx_configurar "$1" || { printf 'configuração: %s\n' "$FX_ERRO" >&2; exit 1; }
  [[ ${#FX_IDS[@]} -eq 0 ]] && { printf 'nenhuma caixa declarada em %s\n' "$FX_REGRAS"; exit 0; }
  if ! fx_carregar ler; then
    printf 'O fluxograma ainda não viu a branch %s (%s).\n' "$FX_BRANCH" "$FX_REGRAS"
    fx_outros_andamentos
    exit 0
  fi
  printf 'Fluxograma da branch %s (%s)\n' "$FX_BRANCH" "$FX_REGRAS"
  printf 'Ponto de partida: %s\n' "${FX_PARTIDA:-nenhum commit}"
  for i in "${!FX_IDS[@]}"; do
    marca="${FX_EST[i]}"
    if fx_disponivel "$i"; then fx_conferir_caixa "$i"; marca="atual (falta: $FX_FALTA)"; fi
    printf '%2d. %s -- %s%s%s\n' "$(( i + 1 ))" "${FX_IDS[i]}" "$marca" "${FX_HORA[i]:+ em ${FX_HORA[i]}}" "${FX_PROVA[i]:+ (${FX_PROVA[i]})}"
  done
  printf 'Histórico:\n'
  awk -F'\t' '{ printf "  %s %s %s %s\n", $2, $4, $5, $6 }' "$FX_BDIR/historico" 2>/dev/null
  fx_outros_andamentos
  exit 0
}

# Andamentos de outras branches que uma sessão segue, com caixa aberta:
# uma linha cada, com as caixas atuais (a pasta da tarefa pode já nem
# existir).
fx_outros_andamentos() {
  local b
  while IFS= read -r b; do
    [[ -z "$b" || "$b" == "$FX_BRANCH" ]] && continue
    FX_BDIR=$(fx_pasta_do_andamento "$b")
    [[ -s "$FX_BDIR/caixas" ]] || continue
    fx_ler_caixas
    fx_atuais
    (( ${#FX_ATUAIS[@]} )) && printf 'Andamento da branch %s, seguido por uma sessão: caixa atual %s\n' "$b" "$(fx_posicao_curta)"
  done < <(cat "$FX_ESTADO"/sessoes/*/andamento 2>/dev/null | sort -u)
}

# --- Entrada -----------------------------------------------------------

# Configuração que falta: barra no momento de antes da ação; nos outros,
# não há ação pra barrar.
fx_falha_de_configuracao() {
  [[ "$MOMENTO" == antes-da-acao ]] || exit 0
  fx_erro "$1 Toda ação fica barrada até a pessoa corrigir (ver COMO-USAR.md, peça 17)."
  exit "$FX_BARRA"
}

MOMENTO="$1"
if declare -F "fx_consulta_$(fx_funcao "$MOMENTO")" >/dev/null; then
  "fx_consulta_$(fx_funcao "$MOMENTO")" "$2"
  exit 0
fi
declare -F "fx_momento_$(fx_funcao "$MOMENTO")" >/dev/null || { fx_descricao "$0" >&2; exit 1; }

FX_ENTRADA=$(cat)
command -v jq >/dev/null 2>&1 || fx_falha_de_configuracao "jq não está instalado: sem ele o fluxograma não lê a ação."
fx_configurar || fx_falha_de_configuracao "configuração: $FX_ERRO."
[[ ${#FX_IDS[@]} -eq 0 ]] && exit 0
fx_ler_entrada
fx_carregar
"fx_momento_$(fx_funcao "$MOMENTO")"
