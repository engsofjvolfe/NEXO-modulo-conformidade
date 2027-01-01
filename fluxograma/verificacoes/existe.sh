# existe:<caminho> -- existe na pasta de trabalho um arquivo do caminho,
# no controle de versão ou novo (os ignorados pelo git não contam).
fx_verificacao_existe() {
  local f
  fx_arquivos | while IFS= read -r f; do [[ -f "$FX_ARVORE/$f" ]] && printf '%s\n' "$f"; done \
    | fx_primeiro_que_bate "$1" existe "criar um arquivo de ${1:-qualquer caminho}"
}
