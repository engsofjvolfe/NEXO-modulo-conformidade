#!/bin/bash
# session_start_reset.sh -- evento: SessionStart, sem matcher (toda sessão)
#
# Achado direto, apontado em sessão anterior: os diários (edit-order.log,
# read-log.txt, partial-read-log.txt) e a ficha (síntese) moravam num
# arquivo único, compartilhado por TODA sessão -- inclusive sessões
# diferentes, rodando ao mesmo tempo, em worktrees diferentes. Além de
# nunca ser limpo de verdade, isso é um bug sério: uma sessão que
# começava (este próprio gancho) ou compactava podia apagar, por baixo
# dos pés de outra sessão em andamento, a prova de que um arquivo tinha
# acabado de ser lido -- o gancho de releitura bloqueando uma releitura
# genuína, achado confirmado ao vivo.
#
# Corrigido na raiz (lib/common.sh, init_session_state): cada sessão
# agora tem sua própria pasta de estado
# (.claude/hooks/state/sessions/<session_id>/), isolada das outras.
# Não existe mais nada pra "resetar" aqui -- sessão nova tem
# session_id novo, pasta vazia sozinha. Este gancho passa a cuidar só
# da limpeza mecânica: arquivar (nunca apagar) a pasta de qualquer
# sessão antiga, parada há mais de SESSION_STALE_SECONDS (3 dias) --
# rede de segurança pra sessão que travou ou foi fechada à força, sem
# disparar o evento normal de encerramento (SessionEnd, ver
# session_end_archive.sh).

source "$(dirname "$0")/lib/common.sh"
read_input

sweep_stale_sessions

exit 0
