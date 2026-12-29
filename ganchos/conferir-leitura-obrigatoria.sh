#!/bin/bash
# conferir-leitura-obrigatoria.sh -- momento: começo ou retomada de
# uma sessão.
#
# A lista de leitura obrigatória do projeto hospedeiro
# (mandatory_reading_doc_paths, lib/common.sh) pode citar um caminho que não
# existe mais (arquivo movido, renomeado, apagado) -- sinal de erro
# tarde demais se só aparecer no meio de uma tarefa, longe do começo da
# sessão. Esta checagem confere, uma vez, no início de cada sessão, se
# cada item da lista existe de verdade no caminho declarado.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

# A lista é da sessão principal (decisions/0067); sessão de assistente do
# módulo (o juiz chamado pelo vigia do git, por exemplo) só faz o que a
# lista "pode:" dele declara (decisions/0072).
[[ -n "$(assistente_do_modulo)" ]] && exit 0

MISSING=""
while IFS= read -r caminho; do
  [[ -z "$caminho" ]] && continue
  caminho=$(na_arvore_atual "$caminho")
  [[ -f "$caminho" ]] || MISSING+="  - $caminho"$'\n'
done < <(mandatory_reading_doc_paths)

if [[ -n "$MISSING" ]]; then
  block "arquivo de leitura obrigatória ausente" "arquivo(s) da lista de leitura obrigatória (arquivo de instruções do projeto hospedeiro) não encontrado(s) em nenhum caminho do projeto:
${MISSING}
Corrija o caminho declarado ou restaure o arquivo antes de continuar."
fi

exit 0
