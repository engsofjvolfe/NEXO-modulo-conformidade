# pr -- abrir um PR: o comando "gh pr create" (ou "gh pr new"), antes de
# rodar, e qualquer PR aberto a partir da branch, depois, aberto de
# qualquer jeito (no fim da resposta, pelo gh, com remoto). Sem alvo.
FX_ELEMENTOS_pr="comando pr"
FX_EFEITO_pr="pr"
FX_RETRATO_NO_FIM_pr=sim

fx_acao_pr() {
  local i
  [[ "$2" == pr ]] && return 0
  fx_palavras_do_elemento "$3"
  [[ "$(fx_programa "${FX_EL_PALAVRAS[0]}")" == gh ]] || return 1
  for (( i = 1; i + 1 < ${#FX_EL_PALAVRAS[@]}; i++ )); do
    [[ "${FX_EL_PALAVRAS[i]}" == pr && ( "${FX_EL_PALAVRAS[i+1]}" == create || "${FX_EL_PALAVRAS[i+1]}" == new ) ]] && return 0
  done
  return 1
}

# Números dos PRs abertos a partir da branch (vazio sem remoto ou sem gh).
fx_pr_abertos() {
  [[ -n "$(fx_git remote)" ]] || return 0
  command -v gh >/dev/null 2>&1 || return 0
  (cd "$FX_ARVORE" && gh pr list --head "$FX_BRANCH" --state open --json number --jq '.[].number' 2>/dev/null)
}

fx_acao_pr_retrato() {
  local n
  while IFS= read -r n; do [[ -n "$n" ]] && printf '%s\t1\n' "$n"; done < <(fx_pr_abertos)
}

fx_acao_pr_texto() { printf 'PR #%s' "$1"; }
