# escrever:<caminho> -- escrever ou editar um arquivo do caminho, pela
# ação da ferramenta ou por redirecionamento no terminal; depois da ação,
# qualquer mudança nele, de qualquer jeito. Sem alvo, qualquer arquivo.
FX_ELEMENTOS_escrever="escrever"
FX_EFEITO_escrever="escrever"
fx_acao_escrever() { fx_caminho_bate "$1" "$3"; }

# Cada arquivo diferente do ponto de partida, com o conteúdo de agora.
fx_acao_escrever_retrato() {
  local f
  while IFS= read -r f; do
    if [[ -f "$FX_ARVORE/$f" ]]; then printf '%s\t%s\n' "$f" "$(fx_git hash-object -- "$f")"
    else printf '%s\tapagado\n' "$f"; fi
  done < <(fx_mudados)
}
