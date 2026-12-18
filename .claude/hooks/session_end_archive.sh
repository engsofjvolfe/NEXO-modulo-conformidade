#!/bin/bash
# session_end_archive.sh -- evento: SessionEnd (dispara quando a sessão
# termina de vez -- diferente de Stop, que dispara a cada resposta)
#
# Gatilho mecânico de limpeza da pasta de estado exclusiva desta sessão
# (.claude/hooks/state/sessions/<session_id>/, ver init_session_state
# em lib/common.sh): assim que a sessão termina de verdade, a pasta
# inteira é arquivada (nunca apagada -- mesma filosofia de todo diário
# deste projeto). Sessão que trava ou é fechada à força, sem disparar
# este evento, fica coberta pela varredura mecânica de
# session_start_reset.sh (limite de 3 dias).

source "$(dirname "$0")/lib/common.sh"
read_input

archive_session_dir "$SESSION_ID"

exit 0
