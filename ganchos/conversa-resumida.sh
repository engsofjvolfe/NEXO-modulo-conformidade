#!/bin/bash
# conversa-resumida.sh -- momento: logo depois de a ferramenta de IA
# resumir a conversa (a IA perde o que tinha lido).
#
# Apaga as leituras da sessão (decisions/0068) e monta o lembrete
# pós-resumo a partir do que o próprio projeto hospedeiro declara
# (peça 1, instructions_file_relpath; peça 8,
# branches_protegidas_nomes; peça 11, lembretes) -- nunca enumera regra
# específica por conteúdo (isso seria opinião de projeto escrita aqui
# dentro); só aponta pra onde reler. Sai como aviso
# (saida_aviso "conversa-resumida", lib/common.sh).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

# A conversa acabou de ser resumida: toda leitura da sessão deixa de
# valer (decisions/0068).
leituras_invalidar

INSTRUCOES=$(instructions_file_path)
BRANCHES=$(branches_protegidas_nomes | tr '\n' '/' | sed 's#/$##')

MSG="Lembrete pos-compactacao: releia ${INSTRUCOES:-o arquivo de instrucoes do projeto} por inteiro, e a lista de leitura obrigatoria declarada nele -- a compactacao perde o que foi carregado automaticamente."
if [[ -n "$BRANCHES" ]]; then
  MSG="$MSG Nunca reescrever nem commitar direto em branch protegida (${BRANCHES}) -- sem excecao."
fi

# Lembretes do proprio projeto (peca 11, momento compactacao).
while IFS= read -r EXTRA; do
  [[ -n "$EXTRA" ]] && MSG="$MSG $EXTRA"
done < <(lembretes_de "compactacao")

saida_aviso "conversa-resumida" "$MSG"
