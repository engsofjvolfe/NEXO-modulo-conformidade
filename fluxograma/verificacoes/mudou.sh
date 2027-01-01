# mudou:<caminho> -- um arquivo do caminho está diferente do ponto de
# partida do fluxograma, em commit ou não (arquivo novo ou apagado
# conta).
fx_verificacao_mudou() { fx_mudados | fx_primeiro_que_bate "$1" mudou "mudar um arquivo de ${1:-qualquer caminho}"; }
