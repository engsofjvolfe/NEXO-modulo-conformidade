#!/bin/bash
# session_start_reminder_compact.sh -- evento: SessionStart, matcher:
# compact
#
# Lembrete pós-compactação -- antes disto, era um echo de texto fixo,
# citando nome de arquivo e de branch do projeto hospedeiro de origem
# deste módulo. Monta o mesmo lembrete em tempo real, a partir do que
# o próprio projeto hospedeiro declara (peça 1, instructions_file_
# relpath; peça 8, branches_protegidas_nomes) -- nunca enumera regra
# específica por conteúdo (isso seria opinião de projeto escrita
# aqui dentro); só aponta pra onde reler.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

# A conversa acabou de ser resumida: toda leitura da sessão deixa de
# valer (decisions/0068).
leituras_invalidar

INSTRUCOES=$(instructions_file_relpath)
BRANCHES=$(branches_protegidas_nomes | tr '\n' '/' | sed 's#/$##')

MSG="Lembrete pos-compactacao: releia ${INSTRUCOES:-o arquivo de instrucoes do projeto} por inteiro, e a lista de leitura obrigatoria declarada nele -- a compactacao perde o que foi carregado automaticamente."
if [[ -n "$BRANCHES" ]]; then
  MSG="$MSG Nunca reescrever nem commitar direto em branch protegida (${BRANCHES}) -- sem excecao."
fi

# Lembretes do proprio projeto (peca 11, momento compactacao).
while IFS= read -r EXTRA; do
  [[ -n "$EXTRA" ]] && MSG="$MSG $EXTRA"
done < <(lembretes_de "compactacao")

echo "$MSG"
