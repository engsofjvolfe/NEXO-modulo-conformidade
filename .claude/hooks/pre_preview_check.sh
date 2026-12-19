#!/bin/bash
# pre_preview_check.sh -- evento: PreToolUse, matcher: Bash
#
# Antes de testar no preview isolado, confirma que a documentação já
# foi escrita pra qualquer código novo ou alterado nesta sessão --
# CLAUDE.md, Passo 3: "documentação vem antes do teste". Substitui um
# gancho do tipo "agent" (segunda inteligência artificial, chamada à
# parte) que fazia essa mesma checagem lendo git status/diff -- ela
# usava um formato de resposta que este tipo de gancho não reconhece
# pra bloquear de verdade (achado no arquivo de achados do módulo
# conformidade), então nunca travava. Aqui o mesmo fato -- código
# tocado (edicao.*) sem os documentos de desenho do módulo tocados
# junto -- é checado por script puro, reaproveitando a mesma ficha
# (síntese) que pre_edit_safety.sh já mantém, sem precisar chamar
# nenhuma IA.
#
# O comando de teste isolado em si é um artefato tipo comando= (peça
# 2, extensão -- lib/convencao.sh, artefato_casar_comando):
# .claude/settings.json não filtra mais por nome de script, sem "if"
# por "preview-up.sh" -- o matcher genérico "Bash" entrega toda
# chamada de Bash aqui, e a checagem de verdade mora só neste script,
# mesmo precedente de decisions/0010/0011.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

COMMAND=$(field '.tool_input.command')
CWD=$(normalize_path "$(field '.cwd')")

# Auto-portão: sem casamento com nenhum artefato tipo comando=
# declarado pelo projeto hospedeiro, nada aqui é da conta deste
# gancho.
CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

if is_authorized; then
  log_override "pre_preview_check" "$(authorized_reason)"
  exit 0
fi

# Módulo com código alterado (via git, não commitado ainda) mas sem os
# dois documentos de desenho (o que o módulo deve ser, e como ele é
# construído por dentro) tocados nesta sessão (edicao.*, mesma fonte
# que o restante do sistema já usa) -- sinal, não certeza (mudança de
# código pode não exigir doc nova), por isso autorizável.
#
# "git diff" sozinho só lista arquivo já rastreado e modificado --
# achado ao vivo, testando este script: um arquivo de código novo
# (nunca commitado, "untracked" pro git) não aparece ali, então um
# módulo inteiro novo, feito nesta sessão, passava por baixo desta
# checagem. "git status --porcelain --untracked-files=all" cobre os
# dois casos (modificado e novo) na mesma chamada.
#
# "É código?" resolvido via artefato_casar_caminho (peça 2): um
# caminho conta como código quando o artefato que ele casa é o
# catálogo do próprio projeto hospedeiro (template terminado em
# "/**", casado por último, depois de qualquer template mais
# específico que o projeto tenha declarado antes dele -- concept.md,
# architecture.md, schemas/, decisions/, o que for) -- nunca mais um
# filtro de pasta hardcoded (antes: grep -Ev
# '/docs/|/schemas/|/decisions/'). Caminho sem nenhum artefato
# declarado casando com ele não conta como código nem como nada --
# este gancho simplesmente não vê esse arquivo.
MODULOS_COM_CODIGO=$(
  git -C "$CWD" status --porcelain --untracked-files=all -- 'modulos/*' 2>/dev/null | awk '{print $2}' |
  while IFS= read -r caminho; do
    [[ -z "$caminho" ]] && continue
    match=$(artefato_casar_caminho "$caminho")
    [[ -z "$match" ]] && continue
    read -r id escopo <<< "$match"
    [[ "$escopo" == "_template" ]] && continue
    modelo=$(artefato_campo "$(artefato_linha_por_id "$id")" "caminho")
    [[ "$modelo" == *'/**' ]] || continue
    echo "$escopo"
  done | sort -u
)
for MOD_NOME in $MODULOS_COM_CODIGO; do
  CONCEPT_TOCADO=false; [[ -n "$(synthesis_age "edicao.${MOD_NOME}.concept")" ]] && CONCEPT_TOCADO=true
  ARCH_TOCADO=false; [[ -n "$(synthesis_age "edicao.${MOD_NOME}.architecture")" ]] && ARCH_TOCADO=true
  if ! $CONCEPT_TOCADO && ! $ARCH_TOCADO; then
    block "documentação antes do teste" "modulos/${MOD_NOME} tem código alterado nesta sessão, mas nem o documento de conceito nem o de arquitetura desse módulo foram tocados -- CLAUDE.md, Passo 3: documentação vem antes do teste. Se a mudança realmente não precisa de documentação nova, use AUTORIZO-TRAVA: <motivo>; senão, escreva a documentação antes de testar."
  fi
done

exit 0
