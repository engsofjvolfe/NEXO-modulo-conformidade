# pr[:<base>] -- abrir um PR: o comando "gh pr create" (ou "gh pr new"),
# antes de rodar, e qualquer PR aberto a partir da branch, depois, aberto
# de qualquer jeito (no fim da resposta, pelo gh, com remoto; fechar ou
# mesclar um PR não é abrir). Com alvo, só PR pra base do alvo (com "*" e
# "**"): o comando diz a base com --base ou -B. Sem alvo, qualquer base.
FX_ELEMENTOS_pr="comando pr"
FX_EFEITO_pr="pr"
FX_RETRATO_NO_FIM_pr=sim

# Base dita nas opções do gh pr create ($@), como o gh lê: --base <b>,
# --base=<b>, -B <b>, -B<b>, -B=<b>; a última vale. 1 = não diz.
fx_pr_base() {
  local base="" achou=false
  while (( $# )); do
    case "$1" in
      --) break ;;
      --base|-B) (( $# >= 2 )) && { base="$2"; achou=true; shift; } ;;
      --base=*) base="${1#--base=}"; achou=true ;;
      -B?*) base="${1#-B}"; base="${base#=}"; achou=true ;;
    esac
    shift
  done
  $achou && printf '%s' "$base"
}

fx_acao_pr() {
  local i base
  [[ "$2" == pr ]] && { fx_caminho_bate "$1" "${3#*:}"; return; }
  fx_palavras_do_elemento "$3"
  [[ "$(fx_programa "${FX_EL_PALAVRAS[0]}")" == gh ]] || return 1
  for (( i = 1; i + 1 < ${#FX_EL_PALAVRAS[@]}; i++ )); do
    [[ "${FX_EL_PALAVRAS[i]}" == pr && ( "${FX_EL_PALAVRAS[i+1]}" == create || "${FX_EL_PALAVRAS[i+1]}" == new ) ]] || continue
    [[ -z "$1" ]] && return 0
    base=$(fx_pr_base "${FX_EL_PALAVRAS[@]:i+2}") || return 1
    fx_caminho_bate "$1" "$base"
    return
  done
  return 1
}

# PRs abertos a partir da branch, em qualquer estado: "<número><TAB><base>
# <TAB><estado>", um por linha (vazio sem remoto ou sem gh; 1 = o gh não
# respondeu).
fx_prs_da_branch() {
  [[ -n "$(fx_git remote)" ]] || return 0
  command -v gh >/dev/null 2>&1 || return 0
  (cd "$FX_ARVORE" && gh pr list --head "$FX_BRANCH" --state all --limit 1000 --json number,baseRefName,state \
    --jq '.[] | "\(.number)\t\(.baseRefName)\t\(.state)"' 2>/dev/null)
}

# Números dos PRs da branch que estão abertos agora.
fx_pr_abertos() { fx_prs_da_branch | awk -F'\t' '$3 == "OPEN" { print $1 }'; }

fx_acao_pr_retrato() {
  local prs n base estado
  prs=$(fx_prs_da_branch) || return 1
  while IFS=$'\t' read -r n base estado; do [[ -n "$n" ]] && printf '%s:%s\t1\n' "$n" "$base"; done <<< "$prs"
  return 0
}

fx_acao_pr_texto() { printf 'PR #%s (base %s)' "${1%%:*}" "${1#*:}"; }
