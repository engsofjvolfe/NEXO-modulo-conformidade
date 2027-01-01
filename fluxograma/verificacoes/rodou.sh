# rodou:"<forma>" -- um comando na forma (palavra por palavra, "*" vale
# uma palavra, "..." no fim vale qualquer resto) rodou sozinho, sem nada
# composto, pela ação de terminal da ferramenta, com código de saída
# zero, enquanto a caixa é atual. Sem alvo, qualquer comando.
fx_verificacao_rodou() {
  local ts cod cmd prova=""
  while IFS=$'\t' read -r ts cod cmd; do
    [[ "$ts" =~ ^[0-9]+$ && "$cod" == 0 ]] && (( ts >= $2 )) || continue
    fx_pedacos "$cmd" && [[ ${#FX_PEDACOS[@]} -eq 1 ]] && fx_palavras "${FX_PEDACOS[0]}" || continue
    if [[ -z "$1" ]] || fx_forma_bate "$1" "${FX_PALAVRAS[@]}"; then prova="rodou \"$cmd\""; fi
  done < <(fx_comandos)
  if [[ -n "$prova" ]]; then fx_sim "$prova"
  else fx_nao "rodar \"${1:-um comando}\" com sucesso"; fi
}
