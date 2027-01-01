# acao:<nome> -- uma ação da ferramenta pelo nome dela (com "*" e "?"),
# pra ação sem tipo na linha "acao:" do bloco. Sem alvo, qualquer ação
# sem tipo.
FX_ELEMENTOS_acao="acao"
fx_acao_acao() { fx_caminho_bate "$1" "$3"; }
