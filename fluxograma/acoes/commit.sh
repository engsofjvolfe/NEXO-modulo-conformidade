# commit -- fazer um commit: o comando "git commit", antes de rodar (as
# opções globais do git antes do subcomando, inclusive as que levam
# valor, não contam), e qualquer commit novo na branch, depois, feito de
# qualquer jeito -- o que chega do remoto (git pull, por exemplo) não é
# commit feito.
FX_ACAO_SEM_ALVO_commit=sim
FX_ELEMENTOS_commit="comando commit"
FX_EFEITO_commit="commit"
FX_COMMIT_OPCOES_COM_VALOR=" -C -c --git-dir --work-tree --namespace --config-env --exec-path "

# Subcomando de um pedaço git ($1... = palavras).
fx_commit_subcomando() {
  [[ "$(fx_programa "$1")" == git ]] || return 1
  shift
  while (( $# )); do
    case "$1" in
      -*) [[ "$FX_COMMIT_OPCOES_COM_VALOR" == *" $1 "* && $# -ge 2 ]] && shift; shift ;;
      *) printf '%s' "$1"; return 0 ;;
    esac
  done
  return 1
}

fx_acao_commit() {
  [[ "$2" == commit ]] && return 0
  fx_palavras_do_elemento "$3"
  [[ "$(fx_commit_subcomando "${FX_EL_PALAVRAS[@]}")" == commit ]]
}

# Cada commit feito no trabalho desde o ponto de partida.
fx_acao_commit_retrato() {
  local c
  while IFS= read -r c; do [[ -n "$c" ]] && printf '%s\t1\n' "$c"; done < <(fx_commits_do_trabalho)
  return 0
}

fx_acao_commit_texto() { printf 'commit %s' "${1:0:12}"; }
