# rodou:"<forma>" -- a última vez que um comando na forma (palavra por
# palavra, "*" vale uma palavra, "..." no fim vale qualquer resto) rodou
# sozinho, sem nada composto, pela ação de terminal da ferramenta, desde
# que a caixa ficou atual, saiu com código zero. Continua conferida depois
# de a caixa passar: se o comando roda de novo e falha, a caixa reabre.
# Sem alvo, qualquer comando.
FX_CONFERE_DEPOIS_rodou=sim

fx_verificacao_rodou() {
  local ts cod cmd ultimo="" ultimo_cod=""
  while IFS=$'\t' read -r -d '' ts cod cmd; do
    [[ "$ts" =~ ^[0-9]+$ ]] && (( ts >= $2 )) || continue
    fx_pedacos "$cmd" && [[ ${#FX_PEDACOS[@]} -eq 1 ]] && fx_palavras "${FX_PEDACOS[0]}" || continue
    [[ -z "$1" ]] || fx_forma_bate "$1" "${FX_PALAVRAS[@]}" || continue
    ultimo="$cmd"; ultimo_cod="$cod"
  done < <(fx_comandos)
  if [[ -n "$ultimo" && "$ultimo_cod" == 0 ]]; then fx_sim "rodou \"$ultimo\""
  elif [[ -n "$ultimo" ]]; then fx_nao "rodar \"${1:-um comando}\" com sucesso (a última vez saiu com ${ultimo_cod:-código desconhecido})"
  else fx_nao "rodar \"${1:-um comando}\" com sucesso"; fi
}
