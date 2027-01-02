# pr-aberto -- existe PR aberto a partir da branch da pasta de trabalho
# (pelo gh, com remoto; usa fx_pr_abertos, da ação pr).
FX_VERIFICACAO_SEM_ALVO_pr_aberto=sim

fx_verificacao_pr_aberto() {
  local n
  n=$(fx_pr_abertos | head -n 1)
  if [[ -n "$n" ]]; then fx_sim "PR #$n aberto"
  else fx_nao "abrir um PR a partir da branch $FX_BRANCH"; fi
}
