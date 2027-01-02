# limpo -- nada fora de commit na pasta de trabalho (a pasta de estado do
# fluxograma não conta).
FX_VERIFICACAO_SEM_ALVO_limpo=sim

fx_verificacao_limpo() {
  local n
  n=$(fx_git status --porcelain --untracked-files=all | cut -c4- | fx_fora_do_estado | wc -l | tr -d ' ')
  if [[ "$n" == 0 ]]; then fx_sim "nada fora de commit"
  else fx_nao "commitar o que está fora de commit ($n arquivo(s))"; fi
}
