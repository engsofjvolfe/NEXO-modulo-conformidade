# lido:<caminho> -- um arquivo do caminho foi lido por inteiro, pela ação
# de ler da ferramenta, nesta sessão, depois do último resumo da
# conversa.
fx_verificacao_lido() { fx_lidos | fx_primeiro_que_bate "$1" lido "ler por inteiro um arquivo de ${1:-qualquer caminho}"; }
