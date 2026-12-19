#!/bin/bash
# post_preview_track.sh -- evento: PostToolUse, matcher: Bash
#
# ATENÇÃO -- limite honesto: isto NÃO prova que o teste funcionou.
# O CLAUDE.md deste projeto não define qual sinal significa "testado
# com sucesso" (a seção "Como rodar o preview isolado" está em
# branco no documento original). Sem essa definição, não existe
# evidência automática de sucesso pra capturar -- só dá pra registrar
# que o ambiente subiu e desceu, como sinal fraco de que algo
# aconteceu. A pergunta de verdade ("funcionou mesmo?") fica pro
# revisor perguntar explicitamente a você, nunca decidida sozinha.
#
# Auto-portão (peça 2, extensão -- artefato tipo comando=,
# lib/convencao.sh): .claude/settings.json não filtra mais por nome
# de script, sem "if" por "preview-up.sh"/"preview-down.sh" (mesmo
# precedente de decisions/0010/0011) -- antes, este gancho confiava
# 100% nesse filtro pra só logar comando de preview; agora confere
# por conta própria, contra os artefatos tipo comando= declarados
# pelo projeto hospedeiro, antes de gravar qualquer linha no log.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

COMMAND=$(field '.tool_input.command')
EXIT_CODE=$(field '.tool_response.exit_code')

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

echo "$(date -u +%FT%TZ) cmd=[$COMMAND] exit=[${EXIT_CODE:-desconhecido}]" >> "$PREVIEW_LOG"

exit 0
