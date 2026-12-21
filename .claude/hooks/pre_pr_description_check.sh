#!/bin/bash
# pre_pr_description_check.sh -- evento: PreToolUse, filtro: Bash(gh pr create *)
#
# Confere se o corpo do PR (o texto passado em --body/--body-file no
# comando "gh pr create") segue o modelo do projeto
# (.github/pull_request_template.md): quatro seções, sempre nesta
# ordem -- "## O que muda", "## Por quê", "## Como testar" e
# "## Checklist do fluxo de documentação". Fato mecânico (o título da
# seção existe no texto, sim ou não), não julgamento sobre o
# conteúdo de cada seção.
#
# --body-file lê o arquivo de verdade, resolvendo caminho relativo
# contra o cwd do próprio comando (mesmo mecanismo de resolve_path_string
# já usado em lib/common.sh) -- fecha o limite que existia antes
# (decisions/0022), registrado em findings.md.

source "$(dirname "$0")/lib/common.sh"
read_input

COMMAND=$(hook_command)
CWD=$(normalize_path "$(hook_cwd)")

# Auto-portão contra falha aberta do filtro `if` (decisions/0011) --
# confirma o próprio padrão de novo, sem depender só do `if` do
# settings.json.
if ! echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+create\b'; then
  exit 0
fi

if is_authorized; then
  log_override "pre_pr_description_check" "$(authorized_reason)"
  exit 0
fi

SOURCE_TEXT=""
if echo "$COMMAND" | grep -Eq -- '--body-file\b'; then
  BODY_FILE_RAW=$(echo "$COMMAND" | sed -E 's/.*--body-file[[:space:]]+//' | awk '{print $1}')
  BODY_FILE_RAW="${BODY_FILE_RAW%\"}"; BODY_FILE_RAW="${BODY_FILE_RAW#\"}"
  BODY_FILE_RAW="${BODY_FILE_RAW%\'}"; BODY_FILE_RAW="${BODY_FILE_RAW#\'}"
  if [[ "$BODY_FILE_RAW" == /* || "$BODY_FILE_RAW" =~ ^[A-Za-z]:/ ]]; then
    BODY_FILE_PATH="$BODY_FILE_RAW"
  else
    BODY_FILE_PATH=$(resolve_path_string "$CWD" "$BODY_FILE_RAW")
  fi
  if [[ ! -f "$BODY_FILE_PATH" ]]; then
    block "corpo do PR (arquivo) não encontrado" "o comando usa --body-file apontando pra '$BODY_FILE_RAW', mas nenhum arquivo foi encontrado em '$BODY_FILE_PATH' -- sem conseguir ler o conteúdo, não dá pra confirmar se segue o modelo do projeto (.github/pull_request_template.md). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  SOURCE_TEXT=$(cat "$BODY_FILE_PATH")
elif echo "$COMMAND" | grep -Eq -- '--body\b'; then
  SOURCE_TEXT="$COMMAND"
else
  block "corpo do PR ausente" "o comando 'gh pr create' não usa --body nem --body-file -- sem corpo nenhum, não tem como seguir o modelo do projeto (.github/pull_request_template.md), que exige as quatro seções (O que muda, Por quê, Como testar, Checklist do fluxo de documentação). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

REQUIRED_HEADINGS=(
  "## O que muda"
  "## Por quê"
  "## Como testar"
  "## Checklist do fluxo de documentação"
)

for heading in "${REQUIRED_HEADINGS[@]}"; do
  if ! echo "$SOURCE_TEXT" | grep -qF -- "$heading"; then
    block "corpo do PR fora do modelo" "o corpo do PR não segue o modelo do projeto (.github/pull_request_template.md) -- falta a seção '$heading'. Reescreva o corpo com as quatro seções na ordem certa (O que muda, Por quê, Como testar, Checklist do fluxo de documentação). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done

exit 0
