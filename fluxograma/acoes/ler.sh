# ler:<caminho> -- ler um arquivo do caminho, pela ação de ler da
# ferramenta, ou procurar e listar arquivos numa pasta que o caminho
# cobre. Sem alvo, qualquer arquivo e qualquer pasta.
FX_ELEMENTOS_ler="ler procurar"
fx_acao_ler() {
  [[ "$2" == ler ]] && { fx_caminho_bate "$1" "$3"; return; }
  if [[ "$3" == . ]]; then fx_caminho_bate "$1" "x"
  else fx_caminho_bate "$1" "$3" || fx_caminho_bate "$1" "$3/x"; fi
}
