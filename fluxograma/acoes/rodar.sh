# rodar:"<forma>" -- rodar um comando na forma, palavra por palavra: "*"
# vale uma palavra, "..." no fim vale qualquer resto. Num comando
# composto, vale por pedaço. Sem alvo, qualquer comando.
FX_ELEMENTOS_rodar="comando"
fx_acao_rodar() {
  [[ -z "$1" ]] && return 0
  fx_palavras_do_elemento "$3"
  fx_forma_bate "$1" "${FX_EL_PALAVRAS[@]}"
}
