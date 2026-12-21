#!/bin/bash
# inicio-da-sessao.sh -- momento: começo de uma sessão nova.
#
# Cada sessão tem sua própria pasta de estado
# (<pasta de estado>/sessions/<sessao>/, lib/common.sh,
# init_session_state), isolada das outras -- sessão nova tem
# identificador novo, pasta vazia sozinha; nada pra "resetar" aqui.
# Este gancho cuida só da limpeza mecânica: arquivar (nunca apagar) a
# pasta de qualquer sessão antiga, parada há mais de
# SESSION_STALE_SECONDS (3 dias) -- rede de segurança pra sessão que
# travou ou foi fechada à força, sem chamar fim-da-sessao.sh.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

sweep_stale_sessions

exit 0
