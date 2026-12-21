#!/bin/bash
# fim-da-sessao.sh -- momento: a sessão terminou de vez (diferente do
# fim de cada resposta).
#
# Gatilho mecânico de limpeza da pasta de estado exclusiva desta sessão
# (<pasta de estado>/sessions/<sessao>/, ver init_session_state
# em lib/common.sh): assim que a sessão termina de verdade, a pasta
# inteira é arquivada (nunca apagada -- mesma filosofia de todo diário
# deste módulo). Sessão que trava ou é fechada à força, sem chamar este
# gancho, fica coberta pela varredura mecânica de inicio-da-sessao.sh
# (limite de 3 dias).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

archive_session_dir "$SESSION_ID"

exit 0
