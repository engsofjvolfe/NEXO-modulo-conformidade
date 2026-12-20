#!/bin/bash
# dispatch_pretooluse.sh -- evento: PreToolUse, matcher: "*"
#
# UNICO arquivo deste sistema de sete pecas que fala com o Claude Code
# (ou qualquer outra ferramenta que adote convencao equivalente de
# evento+JSON na entrada padrao) para o momento PreToolUse. Nenhuma
# peca (lib/convencao.sh) nem a logica de regra abaixo sabe que o
# Claude Code existe -- so este arquivo le o JSON de entrada e decide
# o que chamar. Trocar de ferramenta significa escrever um novo
# arquivo como este, reaproveitando lib/common.sh e lib/convencao.sh
# sem tocar neles.
#
# Cada secao roda dentro de uma subshell -- um "exit" dentro dela
# (block(), lib/common.sh) so termina aquela secao; o despachante
# confere o codigo de saida logo depois e para na primeira que
# bloquear, exit $EC propagando pro Claude Code, replicando "a
# primeira trava que bloqueia, bloqueia" que existia com varios
# ganchos encadeados no settings.json.
#
# Cobre TUDO que hoje dispara em PreToolUse neste modulo -- nao so as
# sete pecas: leitura obrigatoria, guarda de busca ampla, seguranca de
# edicao, higiene de commit, regras de git/gh, revisao/descricao de PR
# e checagem de preview. Nenhum arquivo separado continua ligado direto
# no settings.json pra este evento.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

TOOL_NAME=$(field '.tool_name')
COMMAND=$(field '.tool_input.command')

# ===================================================================
# SECAO 1 -- leitura manual obrigatoria (peca 1). Roda pra TODA
# ferramenta -- equivalente ao antigo matcher "*" de
# pre_mandatory_reading_guard.sh.
# ===================================================================
(
TRANSCRIPT=$(field '.transcript_path')

ensure_worktree_links "$(field '.cwd')"

if [[ "$TOOL_NAME" == "TodoWrite" ]]; then
  exit 0
fi

ALVO_FERRAMENTA="$(normalize_path "$(field '.tool_input.file_path')")$(field '.tool_input.command')$(normalize_path "$(field '.tool_input.path')")$(field '.tool_input.pattern')"
if command_touches_internal_tooling "$ALVO_FERRAMENTA"; then
  exit 0
fi

if [[ "$TOOL_NAME" == "Bash" ]]; then
  echo "$(date -u +%FT%TZ) ${COMMAND}" >> "$BASH_COMMAND_LOG"
  if echo "$COMMAND" | grep -Eq '\b(git|gh)\b'; then
    exit 0
  fi
fi

if is_authorized; then
  log_override "dispatch_pretooluse:leitura_obrigatoria" "$(authorized_reason)"
  exit 0
fi

UNREAD_DOC=$(first_unread_mandatory_doc)

if [[ "$TOOL_NAME" == "Read" ]]; then
  REQUESTED_FILE=$(normalize_path "$(field '.tool_input.file_path')")

  CLAUDE_MD_PATH=$(normalize_path "$(instructions_file_path)")
  TRANSCRIPT_PATH=$(normalize_path "$TRANSCRIPT")
  if { [[ -n "$TRANSCRIPT_PATH" ]] && paths_equal "$REQUESTED_FILE" "$TRANSCRIPT_PATH"; } || \
     { [[ -n "$CLAUDE_MD_PATH" ]] && paths_equal "$REQUESTED_FILE" "$CLAUDE_MD_PATH"; }; then
    exit 0
  fi

  if [[ -n "$UNREAD_DOC" ]]; then
    REQUESTED_BASENAME="${REQUESTED_FILE##*/}"
    IS_MANDATORY_DOC=false
    while IFS= read -r doc; do
      paths_equal "$REQUESTED_FILE" "$doc" && { IS_MANDATORY_DOC=true; break; }
    done < <(mandatory_reading_doc_paths)
    if ! $IS_MANDATORY_DOC; then
      block "Bloqueado: leitura manual obrigatória ainda não feita ('$UNREAD_DOC') -- enquanto sobrar documento da lista, só é permitido usar Read nesses documentos, nunca em outro arquivo primeiro (o arquivo de instruções do projeto exige a leitura deles antes de qualquer outra coisa, sem exceção). Leia '$UNREAD_DOC' antes de ler '$REQUESTED_BASENAME'. LEMBRETE PRA QUEM ESTÁ CONDUZINDO A IA: isso trava de verdade, sem negociação -- a IA deve te contar isso, em poucas palavras, e nunca tentar destravar sozinha. Só você decide se é engano (com AUTORIZO-TRAVA: <motivo>, digitado por você, nunca pela IA)."
    fi
  fi

  OFFSET_PARCIAL=$(field '.tool_input.offset')
  LIMIT_PARCIAL=$(field '.tool_input.limit')
  if [[ -n "$OFFSET_PARCIAL" || -n "$LIMIT_PARCIAL" ]]; then
    if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$REQUESTED_FILE")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
      block "leitura parcial sem leitura completa fresca" "leitura parcial de '$REQUESTED_FILE' sem leitura completa fresca dele nesta sessão. Leia o arquivo inteiro primeiro. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi

  exit 0
fi

if [[ -n "$UNREAD_DOC" ]]; then
  block "Bloqueado: leitura manual obrigatória ainda não feita ('$UNREAD_DOC') -- o arquivo de instruções do projeto exige isso antes de qualquer outra coisa, não só antes de código. Leia (via Read) os seis documentos da lista antes de usar '$TOOL_NAME'. LEMBRETE PRA QUEM ESTÁ CONDUZINDO A IA: isso trava de verdade, sem negociação -- a IA deve te contar isso, em poucas palavras, e nunca tentar destravar sozinha. Só você decide se é engano (com AUTORIZO-TRAVA: <motivo>, digitado por você, nunca pela IA)."
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 1b -- guarda de busca ampla (equivalente a pre_search_guard.sh).
# Roda pra TODA ferramenta que aceite tool_input.command -- nao e lista
# fixa de nome de ferramenta, e reconhecida pelo proprio campo existir.
# ===================================================================
(
[[ -z "$COMMAND" ]] && exit 0

if is_authorized; then
  log_override "dispatch_pretooluse:busca_ampla" "$(authorized_reason)"
  exit 0
fi

ESCALATE_REASON=""

if echo "$COMMAND" | grep -Eq '(^|[;&|]|\bsudo\s)\s*grep\b' || echo "$COMMAND" | grep -Eiq '\bSelect-String\b'; then
  ESCALATE_REASON="'grep'/'Select-String' usado como busca de conteúdo (via $TOOL_NAME) -- mesma proibição de Grep/Glob por iniciativa própria, declarada no arquivo de instruções do projeto, qualquer que seja a ferramenta usada pra rodar o comando."
elif echo "$COMMAND" | grep -Eq '(^|[;&|]|\bsudo\s)\s*find\b' || echo "$COMMAND" | grep -Eiq '\bGet-ChildItem\b.*-Recurse\b|\bgci\b.*-Recurse\b|\bdir\b.*(/s\b|-Recurse\b)'; then
  ESCALATE_REASON="'find'/'Get-ChildItem -Recurse'/'dir /s' usado como busca ampla de arquivo (via $TOOL_NAME) -- mesma proibição de Glob por iniciativa própria, declarada no arquivo de instruções do projeto, qualquer que seja a ferramenta."
elif echo "$COMMAND" | grep -Eq '(^|[;&|]|\bsudo\s)\s*sed\s+-n\b' || echo "$COMMAND" | grep -Eiq '\bGet-Content\b.*-Pattern\b'; then
  ESCALATE_REASON="'sed -n'/'Get-Content -Pattern' usado como filtro de conteúdo (via $TOOL_NAME) -- mesma proibição de Grep por iniciativa própria, declarada no arquivo de instruções do projeto; pra ler um arquivo já conhecido, usar a ferramenta Read."
elif echo "$COMMAND" | grep -Eq '(^|[;&|]|\bsudo\s)\s*ls\b' || echo "$COMMAND" | grep -Eiq '(^|;)\s*(Get-ChildItem|gci|dir)\b'; then
  if echo "$COMMAND" | grep -Eq '(^|\s)-[a-zA-Z]*[Rr][a-zA-Z]*(\s|$)' \
     || echo "$COMMAND" | grep -Eiq '\*|\?|\bRecurse\b' \
     || echo "$COMMAND" | grep -Eq '\b(ls|dir|gci|Get-ChildItem)\b[^|;&]*\|' \
     || [[ $(echo "$COMMAND" | grep -oE '\b(ls|dir|gci|Get-ChildItem)\b[^;&|]*' | wc -w) -gt 4 ]]; then
    ESCALATE_REASON="'ls'/'dir'/'Get-ChildItem' usado de forma ampla (recursivo, com curinga, ou vários caminhos, via $TOOL_NAME) -- mesma proibição de Glob por iniciativa própria, declarada no arquivo de instruções do projeto. Listagem simples de uma pasta específica continua liberada."
  fi
fi

if [[ -n "$ESCALATE_REASON" ]]; then
  jq -n --arg reason "$ESCALATE_REASON" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: $reason
    }
  }'
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 2 -- seguranca de edicao (pecas 2-7), so Write/Edit --
# equivalente ao antigo pre_edit_safety.sh.
# ===================================================================
if [[ "$TOOL_NAME" == "Write" || "$TOOL_NAME" == "Edit" ]]; then
(
FILE_PATH=$(normalize_path "$(field '.tool_input.file_path')")
CWD=$(normalize_path "$(field '.cwd')")
TRANSCRIPT=$(field '.transcript_path')

REL_PATH="${FILE_PATH#$CWD/}"
ARTEFATO_ID=""
ARTEFATO_ESCOPO=""
if [[ -n "$FILE_PATH" ]]; then
  ARTEFATO_MATCH=$(artefato_casar_caminho "$REL_PATH")
  [[ -n "$ARTEFATO_MATCH" ]] && read -r ARTEFATO_ID ARTEFATO_ESCOPO <<< "$ARTEFATO_MATCH"
fi

NEW_CONTENT=""
if [[ "$TOOL_NAME" == "Write" ]]; then
  NEW_CONTENT=$(field '.tool_input.content')
elif [[ "$TOOL_NAME" == "Edit" ]]; then
  NEW_CONTENT=$(field '.tool_input.new_string')
fi
NEW_FRAGMENT="$NEW_CONTENT"

# Itens absolutos (9, 10/11, 17-bloqueio) rodam SEMPRE, antes do portão
# geral de AUTORIZO-TRAVA abaixo -- nenhum deles pode ser pulado só
# porque a trava geral está liberada, inclusive os marcados "sem
# exceção, não é autorizável" (ver decisions/0050).

# 9) Nunca usar emoji.
if [[ -n "$NEW_FRAGMENT" ]] && echo "$NEW_FRAGMENT" | has_emoji; then
  block "emoji" "encontrei um emoji neste texto -- regra geral: nunca usar emojis em nada escrito neste projeto (código, docs, commits, chat). Sem exceção, não é autorizável."
fi

# 10/11) Padrao exigido ou proibido (peca 5) -- cada padrão decide
# sozinho, via padrao_aplicar/padrao_absoluto, se AUTORIZO-TRAVA libera.
if [[ -n "$NEW_FRAGMENT" ]]; then
  while IFS= read -r PADRAO_ID; do
    [[ -z "$PADRAO_ID" ]] && continue
    PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
    PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
    if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$REL_PATH" "$PADRAO_GLOB"; then
      continue
    fi
    if ! padrao_aplicar "$PADRAO_ID" "$NEW_FRAGMENT"; then
      PADRAO_TIPO=$(convencao_campo "$PADRAO_LINHA" "tipo")
      if padrao_absoluto "$PADRAO_ID"; then
        block "padrão '$PADRAO_ID'" "este texto viola o padrão '$PADRAO_ID' (tipo=$PADRAO_TIPO), declarado no arquivo de instruções. Sem exceção, não é autorizável."
      else
        block "padrão '$PADRAO_ID'" "este texto viola o padrão '$PADRAO_ID' (tipo=$PADRAO_TIPO), declarado no arquivo de instruções. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
      fi
    fi
  done < <(padrao_ids_por_superficie "edicao")

  while IFS= read -r PADRAO_ID; do
    [[ -z "$PADRAO_ID" ]] && continue
    PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
    PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
    if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$REL_PATH" "$PADRAO_GLOB"; then
      continue
    fi
    PADRAO_VALOR=$(convencao_campo "$PADRAO_LINHA" "valor")
    [[ -z "$PADRAO_VALOR" ]] && continue
    if echo "$NEW_FRAGMENT" | schema_block_impure "$PADRAO_VALOR"; then
      block "esquema puro" "este texto tem um bloco de esquema embutido (cercado por \`\`\`yaml ou \`\`\`json) que viola o padrão '$PADRAO_ID' -- esquema de dado carrega só dado puro, mesmo embutido num documento. Sem exceção, não é autorizável."
    fi
  done < <(padrao_ids_por_superficie "esquema-embutido")
fi

# 17) Ponteiro-so-aponta (peca 3) -- modo "bloqueio" é absoluto, roda
# sempre; modo "julgamento" (defere a um portao) continua overridable
# pelo AUTORIZO-TRAVA geral, igual aos outros portões, só que agora via
# checagem explícita (perdeu a posição relativa ao portão geral acima).
if [[ -n "$NEW_FRAGMENT" && -n "$ARTEFATO_ID" ]]; then
  MODO_PONTEIRO=$(artefato_so_ponteiro_modo "$ARTEFATO_ID")
  if [[ -n "$MODO_PONTEIRO" ]] && linha_ponteiro_violada "$NEW_FRAGMENT"; then
    if [[ "$MODO_PONTEIRO" == "bloqueio" ]]; then
      block "ponteiro só aponta" "'$ARTEFATO_ID' só deve apontar (link + frase curta), nunca descrever o que outro documento já diz -- encontrei uma linha de lista longa sem link markdown. Sem exceção, não é autorizável."
    elif ! is_authorized; then
      PORTAO_PONTEIRO_LINHA=$(portao_por_id "$ARTEFATO_ID")
      if [[ -z "$PORTAO_PONTEIRO_LINHA" ]]; then
        block "ponteiro só aponta" "so-ponteiro=sim declarado pra '$ARTEFATO_ID' sem nenhum portao: correspondente no arquivo de instruções -- lacuna de configuração, falha fechada."
      elif ! portao_confirmado "$ARTEFATO_ID"; then
        PERGUNTA_PONTEIRO=$(portao_campo "$PORTAO_PONTEIRO_LINHA" "pergunta")
        CONFIRMACAO_PONTEIRO=$(portao_campo "$PORTAO_PONTEIRO_LINHA" "confirmacao")
        block "ponteiro só aponta" "${PERGUNTA_PONTEIRO:-'$ARTEFATO_ID' parece ter uma linha longa sem link markdown.} Se estiver tudo certo, responda com a frase exata '$CONFIRMACAO_PONTEIRO'; se isso for engano, use AUTORIZO-TRAVA: <motivo>."
      fi
    fi
  fi
fi

if is_authorized; then
  log_override "dispatch_pretooluse:edicao" "$(authorized_reason)"
  exit 0
fi

# 1) Reler antes de editar/sobrescrever.
if [[ -n "$FILE_PATH" ]] && { [[ "$TOOL_NAME" == "Edit" ]] || { [[ "$TOOL_NAME" == "Write" ]] && [[ -f "$FILE_PATH" ]]; }; }; then
  if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$FILE_PATH")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
    if [[ -n "$(synthesis_get_bytes "leitura_bytes.$(path_key "$FILE_PATH")")" ]]; then
      block "releitura" "$FILE_PATH foi lido nesta sessão, mas não está fresco o bastante -- pode estar desatualizado na memória. Releia antes de editar/sobrescrever, ou use AUTORIZO-TRAVA: <motivo>."
    else
      block "releitura" "não encontrei rastro de que $FILE_PATH foi lido (via Read) nesta sessão antes desta edição/escrita. Se já leu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 2) Escrever fora de uma worktree.
if [[ -n "$FILE_PATH" && "$CWD" != *"/.claude/worktrees/"* ]] && ! is_internal_tooling_path "$FILE_PATH"; then
  block "worktree" "escrita fora de uma worktree própria. Se isso for intencional, use AUTORIZO-TRAVA: <motivo>."
fi

# 3) Leitura manual obrigatória antes de qualquer código.
if ! is_internal_tooling_path "$FILE_PATH"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block "leitura obrigatória" "leitura manual obrigatória ainda não feita ou desatualizada ('$UNREAD_DOC') -- nenhum código antes disso. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 4/5) Dependencia entre artefatos (peca 2, depende-de=).
if [[ -n "$FILE_PATH" ]]; then
  PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$REL_PATH" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR")
  if [[ -n "$PAI_NAO_FRESCO" ]]; then
    read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
    block "ordem de escrita" "editando $FILE_PATH, que depende de '$PAI_ID' ($PAI_CAMINHO, declarado via depende-de= no arquivo de instruções), sem leitura fresca dele nesta sessão. Releia $PAI_CAMINHO antes, ou use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 5b) Dependencia que exige ESCRITA do pai, nao so leitura (peca 2,
# depende-de-escrita=) -- mecanico, nunca pergunta a uma IA se a
# escrita "era necessaria": so confere se o pai foi de fato editado
# nesta sessao, neste escopo. Quem decide liberar sem editar o pai e
# sempre a pessoa, via AUTORIZO-TRAVA.
if [[ -n "$FILE_PATH" ]]; then
  PAI_NAO_ESCRITO=$(artefato_pai_nao_escrito "$REL_PATH")
  if [[ -n "$PAI_NAO_ESCRITO" ]]; then
    read -r PAI_ESCRITA_ID PAI_ESCRITA_CAMINHO <<< "$PAI_NAO_ESCRITO"
    block "ordem de escrita" "editando $FILE_PATH, que depende de '$PAI_ESCRITA_ID' ($PAI_ESCRITA_CAMINHO, declarado via depende-de-escrita= no arquivo de instruções) ter sido ESCRITO nesta sessão -- só leitura não basta aqui. Escreva $PAI_ESCRITA_CAMINHO antes, ou, se nada precisava mudar nele desta vez, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 6) Ultimo-do-escopo (peca 4).
if [[ -n "$FILE_PATH" ]]; then
  ULTIMO_VIOLADO=$(artefato_ultimo_do_escopo_violado "$REL_PATH")
  if [[ -n "$ULTIMO_VIOLADO" ]]; then
    block "ordem de escrita" "'$ULTIMO_VIOLADO' já foi tocado nesta sessão, no mesmo escopo de $FILE_PATH -- '$ULTIMO_VIOLADO' é marcado como o último artefato do escopo (ultimo-do-escopo=sim), deveria ser sempre a última coisa tocada. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  if [[ -n "$ARTEFATO_ID" ]] && artefato_ultimo_do_escopo "$ARTEFATO_ID" && [[ -f "$FILE_PATH" ]]; then
    if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$FILE_PATH")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
      block "releitura" "escrevendo $FILE_PATH ('$ARTEFATO_ID', último do escopo) sem leitura fresca dele nesta sessão -- confirme o estado atual antes de sobrescrever. Releia $FILE_PATH antes, ou use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 7/8) Sincronia de estado (peca 6).
if [[ -n "$FILE_PATH" ]]; then
  OLD_TEXT_SYNC=""
  if [[ "$TOOL_NAME" == "Write" ]]; then
    [[ -f "$FILE_PATH" ]] && OLD_TEXT_SYNC=$(cat "$FILE_PATH" 2>/dev/null)
  elif [[ "$TOOL_NAME" == "Edit" ]]; then
    OLD_TEXT_SYNC=$(field '.tool_input.old_string')
  fi
  SINCRONIA_PENDENTE=$(sincronia_pendentes_para_arquivo "$REL_PATH" "$OLD_TEXT_SYNC" "$NEW_CONTENT" | head -n 1)
  if [[ -n "$SINCRONIA_PENDENTE" ]]; then
    block "sincronia" "esta edição muda o estado de $FILE_PATH, mas '$SINCRONIA_PENDENTE' ainda não foi tocado nesta sessão -- precisa acompanhar junto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 12) "Antes e depois" em documento nunca versionado -- fora de escopo
# da generalizacao de peca 5 (eixo historico de versionamento).
if [[ -n "$NEW_FRAGMENT" && "$FILE_PATH" == *.md ]] && git -C "$CWD" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  HAS_HISTORY=$(git -C "$CWD" log --oneline -- "$FILE_PATH" 2>/dev/null | head -n 1)
  if [[ -z "$HAS_HISTORY" ]] && echo "$NEW_FRAGMENT" | grep -Eiq 'era assim|ficou assim|antes:|anteriormente era|mudou de.*para'; then
    block "versionamento" "$FILE_PATH nunca foi versionado (sem commit no histórico) e este texto usa linguagem de 'antes e depois' -- o que está sendo implementado e nunca foi versionado não entra como correção. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 13/14-15/16) Portoes de julgamento (peca 7), gatilho por caminho.
if [[ -n "$FILE_PATH" ]]; then
  while IFS= read -r PORTAO_ID; do
    [[ -z "$PORTAO_ID" ]] && continue
    portao_suprimido "$PORTAO_ID" "$ARTEFATO_ESCOPO" && continue
    portao_confirmado "$PORTAO_ID" && continue
    PORTAO_LINHA=$(portao_por_id "$PORTAO_ID")
    PERGUNTA=$(portao_campo "$PORTAO_LINHA" "pergunta")
    CONFIRMACAO=$(portao_campo "$PORTAO_LINHA" "confirmacao")
    block "portão '$PORTAO_ID'" "${PERGUNTA:-confirme antes de continuar.} Se estiver tudo certo, responda com a frase exata '$CONFIRMACAO'; se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  done < <(portao_casar_arquivo "$REL_PATH")
fi

# 18) Conteudo repetido entre documentos do mesmo escopo -- segunda
# opiniao de verdade, chamada como subagente (ferramenta Agent comum,
# nunca gancho "agent" nativo -- esse perde acesso a ferramenta no modo
# automatico, achado ao vivo). Mesmo assistente que faz a checagem de
# referencia cruzada do /revisar-pr (revisor-referencias-cruzadas),
# chamado aqui com alcance "modulo atual" em vez de "repositorio
# inteiro" -- um so arquivo de agente, nunca dois que podem divergir
# (ver decisions/0057, nota de acompanhamento). Sem prova fresca
# (registro gravado so por esse subagente, mais novo que a ultima
# edicao deste escopo), bloqueia e instrui a chamar o subagente.
if [[ -n "$NEW_FRAGMENT" && -n "$ARTEFATO_ID" ]] && ! is_authorized; then
  ULTIMA_EDICAO_ESCOPO=""
  if [[ -s "$EDIT_LOG" ]]; then
    while IFS= read -r LINHA_LOG; do
      [[ -z "$LINHA_LOG" ]] && continue
      TS_LOG=$(echo "$LINHA_LOG" | awk '{print $1}')
      CAMINHO_LOG=$(echo "$LINHA_LOG" | cut -d' ' -f2-)
      MATCH_LOG=$(artefato_casar_caminho "$CAMINHO_LOG")
      [[ -z "$MATCH_LOG" ]] && continue
      read -r _ ESCOPO_LOG <<< "$MATCH_LOG"
      [[ "$ESCOPO_LOG" == "$ARTEFATO_ESCOPO" ]] && ULTIMA_EDICAO_ESCOPO="$TS_LOG"
    done < "$EDIT_LOG"
  fi
  if [[ -n "$ULTIMA_EDICAO_ESCOPO" ]]; then
    ULTIMA_REVISAO_ESCOPO=""
    if [[ -s "$CONTEUDO_REPETIDO_LOG" ]]; then
      ULTIMA_REVISAO_ESCOPO=$(grep -F " ${ARTEFATO_ESCOPO}" "$CONTEUDO_REPETIDO_LOG" | tail -n 1 | awk '{print $1}')
    fi
    if [[ -z "$ULTIMA_REVISAO_ESCOPO" || "$ULTIMA_REVISAO_ESCOPO" < "$ULTIMA_EDICAO_ESCOPO" ]]; then
      block "conteúdo repetido" "nenhuma checagem de conteúdo repetido, mais nova que a última edição do escopo '$ARTEFATO_ESCOPO', registrada em $CONTEUDO_REPETIDO_LOG. Chame agora o subagente 'revisor-referencias-cruzadas' (ferramenta Agent), pedindo o alcance 'módulo atual' pra este escopo -- ele grava a prova sozinho ao terminar. Se não houver nada a checar, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC
fi

# ===================================================================
# SECAO 3 e 4 -- higiene de commit (peca 5/2/4/6/7, so "git commit") e
# checagem de preview (peca 2, extensao comando=) -- ambas so Bash,
# cada uma com auto-portao proprio (so agem se a condicao bater).
# ===================================================================
if [[ "$TOOL_NAME" == "Bash" ]]; then
(
CWD=$(field '.cwd')
TRANSCRIPT=$(field '.transcript_path')

if ! echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+commit\b'; then
  exit 0
fi

while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  if ! padrao_aplicar "$PADRAO_ID" "$COMMAND"; then
    if padrao_absoluto "$PADRAO_ID"; then
      block "padrão '$PADRAO_ID'" "a mensagem de commit viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Sem exceção, não é autorizável."
    else
      block "padrão '$PADRAO_ID'" "a mensagem de commit viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
done < <(padrao_ids_por_superficie "commit-mensagem")

if git -C "$CWD" diff --cached -U0 2>/dev/null | has_emoji; then
  block "emoji" "encontrei um emoji num arquivo que entraria neste commit."
fi

if echo "$COMMAND" | has_emoji; then
  block "emoji" "encontrei um emoji na própria mensagem do commit."
fi

STAGED_FILES=$(git -C "$CWD" diff --cached --name-only 2>/dev/null)
for f in $STAGED_FILES; do
  CONTENT=$(git -C "$CWD" show ":$f" 2>/dev/null)
  while IFS= read -r PADRAO_ID; do
    [[ -z "$PADRAO_ID" ]] && continue
    PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
    PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
    if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$f" "$PADRAO_GLOB"; then
      continue
    fi
    if ! padrao_aplicar "$PADRAO_ID" "$CONTENT"; then
      if padrao_absoluto "$PADRAO_ID"; then
        block "padrão '$PADRAO_ID'" "$f viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Sem exceção, não é autorizável."
      else
        block "padrão '$PADRAO_ID'" "$f viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
      fi
    fi
  done < <(padrao_ids_por_superficie "commit-diff")
  while IFS= read -r PADRAO_ID; do
    [[ -z "$PADRAO_ID" ]] && continue
    PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
    PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
    if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$f" "$PADRAO_GLOB"; then
      continue
    fi
    PADRAO_VALOR=$(convencao_campo "$PADRAO_LINHA" "valor")
    [[ -z "$PADRAO_VALOR" ]] && continue
    if echo "$CONTENT" | schema_block_impure "$PADRAO_VALOR"; then
      block "esquema puro" "$f tem um bloco de esquema embutido (cercado por \`\`\`yaml ou \`\`\`json) que viola o padrão '$PADRAO_ID'. Esquema de dado carrega só dado puro, mesmo embutido num documento. Sem exceção, não é autorizável."
    fi
  done < <(padrao_ids_por_superficie "esquema-embutido")
done

if is_authorized; then
  log_override "dispatch_pretooluse:commit" "$(authorized_reason)"
  exit 0
fi

if ! is_internal_tooling_path "$CWD"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block "leitura obrigatória" "não encontrei rastro de leitura (via Read) de '$UNREAD_DOC' nesta sessão. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

for f in $STAGED_FILES; do
  PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$f" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR")
  if [[ -n "$PAI_NAO_FRESCO" ]]; then
    read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
    block "ordem de escrita" "$f depende de '$PAI_ID' ($PAI_CAMINHO, declarado via depende-de= no arquivo de instruções), sem leitura fresca dele nesta sessão. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  PAI_NAO_ESCRITO=$(artefato_pai_nao_escrito "$f")
  if [[ -n "$PAI_NAO_ESCRITO" ]]; then
    read -r PAI_ESCRITA_ID PAI_ESCRITA_CAMINHO <<< "$PAI_NAO_ESCRITO"
    block "ordem de escrita" "$f depende de '$PAI_ESCRITA_ID' ($PAI_ESCRITA_CAMINHO, declarado via depende-de-escrita= no arquivo de instruções) ter sido escrito nesta sessão -- só leitura não basta aqui. Se nada precisava mudar nele, use AUTORIZO-TRAVA: <motivo>."
  fi
done

NEW_DOCS=$(git -C "$CWD" diff --cached --name-only --diff-filter=A -- '*.md' 2>/dev/null)
if [[ -n "$NEW_DOCS" ]]; then
  for f in $NEW_DOCS; do
    if git -C "$CWD" show ":$f" 2>/dev/null | grep -Eiq 'era assim|ficou assim|antes:|anteriormente era|mudou de.*para'; then
      block "versionamento" "$f é documento novo mas usa linguagem de 'antes e depois'. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  done
fi

if [[ -f "$EDIT_LOG" ]]; then
  VIOLACAO_ULTIMO=$(artefato_ultimo_violacoes_em_log "$EDIT_LOG" | head -n 1)
  if [[ -n "$VIOLACAO_ULTIMO" ]]; then
    read -r ID_ULTIMO ID_ENTRADA CAMINHO_ENTRADA <<< "$VIOLACAO_ULTIMO"
    block "handoff por último" "'$ID_ULTIMO' já tinha sido tocado nesta sessão quando '$ID_ENTRADA' ($CAMINHO_ENTRADA) foi editado depois, no mesmo escopo -- '$ID_ULTIMO' é marcado como o último artefato do escopo (ultimo-do-escopo=sim), deveria ser sempre a última coisa tocada. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

INSTRUCOES_RELPATH=$(instructions_file_relpath)
if [[ -n "$INSTRUCOES_RELPATH" ]]; then
  INSTRUCOES_CHANGED=$(git -C "$CWD" diff --cached --name-only -- "$INSTRUCOES_RELPATH" 2>/dev/null)
  if [[ -n "$INSTRUCOES_CHANGED" ]]; then
    HOOK_FILES_CHANGED=$(git -C "$CWD" diff --cached --name-only -- '.claude/hooks/*' '.claude/settings.json' 'scripts-hooks/*' 2>/dev/null)
    if [[ -z "$HOOK_FILES_CHANGED" ]]; then
      block "instruções sem gancho correspondente" "$INSTRUCOES_RELPATH mudou neste commit e nenhum arquivo de hook (.claude/hooks/, .claude/settings.json, scripts-hooks/) mudou junto. Confirme se a regra nova/alterada precisa de mecanismo correspondente, ou se é ajuste que não se mecaniza (prosa, contexto). Se já confirmou, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

for f in $STAGED_FILES; do
  OLD_SYNC=$(git -C "$CWD" show "HEAD:$f" 2>/dev/null)
  NEW_SYNC=$(git -C "$CWD" show ":$f" 2>/dev/null)
  SINCRONIA_PENDENTE=$(sincronia_pendentes_para_arquivo "$f" "$OLD_SYNC" "$NEW_SYNC" | head -n 1)
  if [[ -n "$SINCRONIA_PENDENTE" ]]; then
    block "sincronia" "$f muda de estado neste commit, mas '$SINCRONIA_PENDENTE' ainda não foi tocado nesta sessão -- precisa acompanhar junto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done

while IFS= read -r LINHA_PORTAO; do
  [[ -z "$LINHA_PORTAO" ]] && continue
  PORTAO_ID=$(convencao_primeiro_token "$LINHA_PORTAO")
  [[ "$(portao_gatilho_tipo "$PORTAO_ID")" == "contagem" ]] || continue
  while IFS= read -r ESCOPO_EXCEDIDO; do
    [[ -z "$ESCOPO_EXCEDIDO" ]] && continue
    portao_suprimido "$PORTAO_ID" "$ESCOPO_EXCEDIDO" && continue
    portao_confirmado "$PORTAO_ID" && continue
    PERGUNTA=$(portao_campo "$LINHA_PORTAO" "pergunta")
    CONFIRMACAO=$(portao_campo "$LINHA_PORTAO" "confirmacao")
    block "portão '$PORTAO_ID'" "${PERGUNTA:-confirme antes de commitar.} (escopo '$ESCOPO_EXCEDIDO'). Se estiver tudo certo, responda com a frase exata '$CONFIRMACAO'; se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  done < <(portao_contagem_excedida "$PORTAO_ID" "$CWD")
done < <(portoes_linhas)

VIOLACAO_PENDENCIA=$(pendencias_resolvidas_violacoes_commit "$CWD" | head -n 1)
if [[ -n "$VIOLACAO_PENDENCIA" ]]; then
  read -r CAMINHO_PEND ID_PEND <<< "$VIOLACAO_PENDENCIA"
  block "pendência resolvida sem ponteiro" "$CAMINHO_PEND marca um item como resolvido (regra '$ID_PEND', declarada no arquivo de instruções) com um resumo longo, sem link markdown, em vez de só apontar pra onde a decisão mora de verdade. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# -------------------------------------------------------------------
# SECAO 3b -- regras de git (branch protegida/de integração/estável,
# --no-ff, base do PR, etc.) -- equivalente a pre_git_rules.sh. Nome
# de branch nunca fixo -- lido de branches_protegidas_linhas/
# branch_do_papel (peça 8, lib/convencao.sh), declarado no arquivo de
# instruções do projeto hospedeiro.
# -------------------------------------------------------------------
(
CWD=$(normalize_path "$(field '.cwd')")
TRANSCRIPT=$(field '.transcript_path')

if ! echo "$COMMAND" | grep -Eq '\bgit\b|\bgh\b'; then
  exit 0
fi

BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null)
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")
BRANCH_ESTAVEL=$(branch_do_papel "estavel")

IS_REWRITE=false
if echo "$COMMAND" | grep -Eq '\brebase\b|\bcommit[[:space:]]+--amend\b|\breset[[:space:]]+--hard\b|\bpush[[:space:]]+--force\b|[[:space:]]-f([[:space:]]|$)'; then
  IS_REWRITE=true
fi

if branch_e_protegida "$BRANCH" && $IS_REWRITE; then
  if confirmation_confirmed "sobrescrever-branch-protegida"; then
    log_override "dispatch_pretooluse:git_rules" "reescrita de histórico em $BRANCH: $(cat "${CONFIRM_DIR}/sobrescrever-branch-protegida" 2>/dev/null)"
  else
    block "reescrita de histórico" "reescrever histórico não é permitido em '$BRANCH' (branch protegida, declarada no arquivo de instruções) -- AUTORIZO-TRAVA não libera isso, de propósito (risco grande demais pra confirmação genérica de rotina). Só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>."
  fi
fi

GIT_DIR=$(git -C "$CWD" rev-parse --git-dir 2>/dev/null)
MERGE_EM_ANDAMENTO=false
[[ -n "$GIT_DIR" && -f "$GIT_DIR/MERGE_HEAD" ]] && MERGE_EM_ANDAMENTO=true
if branch_e_protegida "$BRANCH" && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+commit\b' && ! echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b' && ! $MERGE_EM_ANDAMENTO; then
  if confirmation_confirmed "sobrescrever-branch-protegida"; then
    log_override "dispatch_pretooluse:git_rules" "commit direto em $BRANCH: $(cat "${CONFIRM_DIR}/sobrescrever-branch-protegida" 2>/dev/null)"
  else
    block "commit direto em branch protegida" "commit novo direto em '$BRANCH' (branch protegida) não é permitido -- AUTORIZO-TRAVA não libera isso, de propósito. Todo trabalho nasce numa branch de tarefa, numa worktree própria (ver regras gerais do projeto, secao Trabalho em multiplas frentes); '$BRANCH' só recebe conteúdo por 'git merge --no-ff', nunca por 'git commit' direto. Se for mesmo necessário, só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>."
  fi
fi

if [[ -n "$BRANCH_INTEGRACAO" && "$BRANCH" == "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  if ! echo "$COMMAND" | grep -q -- '--no-ff'; then
    block "merge sem --no-ff" "merge em '$BRANCH_INTEGRACAO' (branch de integração) sempre usa --no-ff. Só adicionar a flag, não precisa de autorização."
  fi
fi

if [[ -n "$BRANCH_ESTAVEL" ]] && echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+create\b'; then
  if echo "$COMMAND" | grep -Eq "\\-\\-base[[:space:]]+${BRANCH_ESTAVEL}\\b"; then
    block "PR com base errada" "PR nunca vai direto pra '$BRANCH_ESTAVEL' (branch estável)${BRANCH_INTEGRACAO:+, sempre pra '$BRANCH_INTEGRACAO'}."
  fi
fi

if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+remove\b'; then
  WT_PATH=$(echo "$COMMAND" | sed -E 's#.*worktree[[:space:]]+remove[[:space:]]+##' | awk '{print $1}')
  FULL_WT_PATH="${CWD}/${WT_PATH}"
  if [[ -f "${FULL_WT_PATH}/gradlew" ]]; then
    (cd "${FULL_WT_PATH}" && ./gradlew --stop) >/dev/null 2>&1
  fi
fi

if is_authorized; then
  log_override "dispatch_pretooluse:git_rules" "$(authorized_reason)"
  exit 0
fi

if $IS_REWRITE && [[ -f "$TRANSCRIPT" ]]; then
  if ! grep -Eq 'git log|git reflog|git ls-remote|git fetch' "$TRANSCRIPT"; then
    block "investigar antes de reescrever" "antes de reescrever histórico, confira o estado real primeiro (git log, git reflog, git ls-remote ou git fetch). Se já conferiu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+(checkout|switch)\b' && [[ "$CWD" != *"/.claude/worktrees/"* ]]; then
  if ! echo "$COMMAND" | grep -Eq '\bcheckout\b.*--[[:space:]]'; then
    block "branch fora de worktree" "trocar de branch fora de uma worktree. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

if [[ -n "$BRANCH_INTEGRACAO" && "$BRANCH" == "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  MERGE_TARGET=$(echo "$COMMAND" | sed -E 's/.*\bmerge\b//' | tr ' ' '\n' | grep -Ev '^-' | grep -v '^$' | head -n 1)
  if [[ -n "$MERGE_TARGET" ]]; then
    PR_COUNT=$(gh pr list --state all --head "$MERGE_TARGET" --json number 2>/dev/null | jq 'length' 2>/dev/null)
    if [[ "${PR_COUNT:-0}" -eq 0 ]]; then
      block "merge sem PR" "nenhum PR (aberto, fechado ou mesclado) encontrado com origem no branch '$MERGE_TARGET' -- o arquivo de instruções do projeto exige PR sempre antes de mesclar em '$BRANCH_INTEGRACAO', nunca merge direto. Se isso for engano (gh não autenticado, PR criado por outro caminho), use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

if [[ -n "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+add\b' && echo "$COMMAND" | grep -Eq "(^|[[:space:]])${BRANCH_INTEGRACAO}([[:space:]]|\$)" && ! echo "$COMMAND" | grep -q "origin/${BRANCH_INTEGRACAO}"; then
  block "worktree pode nascer desatualizada" "'git worktree add' com base '$BRANCH_INTEGRACAO' (ref local) pode criar uma worktree atrasada em relação ao remoto -- já aconteceu de verdade (uma worktree nasceu 11 minutos depois de uma mesclagem já aceita no remoto). Rode 'git fetch origin $BRANCH_INTEGRACAO' e use 'origin/$BRANCH_INTEGRACAO' como base em vez de '$BRANCH_INTEGRACAO'. Se isso for engano (ref local já confirmada fresca agora mesmo), use AUTORIZO-TRAVA: <motivo>."
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# -------------------------------------------------------------------
# SECAO 3c -- revisao e descricao de PR -- so "gh pr create" --
# equivalente a pre_pr_review_check.sh + pre_pr_description_check.sh.
# -------------------------------------------------------------------
(
if ! echo "$COMMAND" | grep -Eq '\bgh[[:space:]]+pr[[:space:]]+create\b'; then
  exit 0
fi

if is_authorized; then
  log_override "dispatch_pretooluse:pr_review" "$(authorized_reason)"
  exit 0
fi

if [[ -s "$EDIT_LOG" ]]; then
  LAST_EDIT=$(tail -n 1 "$EDIT_LOG" | awk '{print $1}')
  if [[ ! -s "$PR_REVIEW_LOG" ]]; then
    block "revisão de PR faltando" "nenhuma revisão de PR (comando /revisar-pr) registrada nesta sessão -- rode /revisar-pr antes de abrir o PR. Se já revisou de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
  LAST_REVIEW=$(tail -n 1 "$PR_REVIEW_LOG" | awk '{print $1}')
  if [[ "$LAST_REVIEW" < "$LAST_EDIT" ]]; then
    block "revisão de PR desatualizada" "a última revisão de PR (/revisar-pr) é anterior à última edição desta tarefa -- algo mudou depois da revisão. Rode /revisar-pr de novo, ou, se a mudança não afeta o que os revisores checam, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

if echo "$COMMAND" | grep -Eq -- '--body-file\b'; then
  exit 0
fi

if ! echo "$COMMAND" | grep -Eq -- '--body\b'; then
  block "corpo do PR ausente" "o comando 'gh pr create' não usa --body nem --body-file -- sem corpo nenhum, não tem como seguir o modelo do projeto (.github/pull_request_template.md), que exige as quatro seções (O que muda, Por quê, Como testar, Checklist do fluxo de documentação). Use --body com o modelo preenchido, ou scripts/abrir-pr.sh. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

REQUIRED_HEADINGS=(
  "## O que muda"
  "## Por quê"
  "## Como testar"
  "## Checklist do fluxo de documentação"
)
for heading in "${REQUIRED_HEADINGS[@]}"; do
  if ! echo "$COMMAND" | grep -qF -- "$heading"; then
    block "corpo do PR fora do modelo" "o corpo do PR não segue o modelo do projeto (.github/pull_request_template.md) -- falta a seção '$heading'. Reescreva o corpo com as quatro seções na ordem certa (O que muda, Por quê, Como testar, Checklist do fluxo de documentação). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

(
CWD=$(normalize_path "$(field '.cwd')")

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

if is_authorized; then
  log_override "dispatch_pretooluse:preview" "$(authorized_reason)"
  exit 0
fi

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
    block "documentação antes do teste" "modulos/${MOD_NOME} tem código alterado nesta sessão, mas nem o documento de conceito nem o de arquitetura desse módulo foram tocados -- o arquivo de instruções do projeto já determina que documentação vem antes do teste. Se a mudança realmente não precisa de documentação nova, use AUTORIZO-TRAVA: <motivo>; senão, escreva a documentação antes de testar."
  fi
done

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC
fi

exit 0
