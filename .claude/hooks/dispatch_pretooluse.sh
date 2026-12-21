#!/bin/bash
# dispatch_pretooluse.sh -- evento: PreToolUse, matcher: "*"
#
# UNICO arquivo deste sistema de sete pecas que fala com o Claude Code
# (ou qualquer outra ferramenta que adote convencao equivalente de
# evento+JSON na entrada padrao) para o momento PreToolUse. Nenhuma
# peca (lib/convencao.sh) nem a logica de regra abaixo sabe que o
# Claude Code existe -- a forma real do JSON de entrada so e conhecida
# pelos tradutores hook_* de lib/common.sh (decisions/0058); este
# arquivo so chama esses nomes genericos e decide o que rodar.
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

TOOL_NAME=$(hook_tool_name)
COMMAND=$(hook_command)

# ===================================================================
# SECAO 1 -- leitura manual obrigatoria (peca 1). Roda pra TODA
# ferramenta -- equivalente ao antigo matcher "*" de
# pre_mandatory_reading_guard.sh.
# ===================================================================
(
TRANSCRIPT=$(hook_transcript_path)

ensure_worktree_links "$(hook_cwd)"

if [[ "$TOOL_NAME" == "TodoWrite" ]]; then
  exit 0
fi

# Assistente (subagente ou verificador tipo agent) so lendo: leitura
# obrigatoria, leitura parcial e a pergunta de fluxo=sim sao regra de
# quem trabalha na sessao principal, nunca de quem so confere uma parte
# -- ler nao muda nada (decisions/0067). Tudo que muda arquivo, e todo
# comando, continua passando pelas mesmas travas.
if [[ -n "$(hook_agent_id)" && "$TOOL_NAME" =~ ^(Read|Grep|Glob)$ ]]; then
  exit 0
fi

ALVO_FERRAMENTA="$(normalize_path "$(hook_file_path)")$(hook_command)$(normalize_path "$(hook_search_path)")$(hook_search_pattern)"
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
  REQUESTED_FILE=$(normalize_path "$(hook_file_path)")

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

  OFFSET_PARCIAL=$(hook_read_offset)
  LIMIT_PARCIAL=$(hook_read_limit)
  if [[ -n "$OFFSET_PARCIAL" || -n "$LIMIT_PARCIAL" ]]; then
    if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$REQUESTED_FILE")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
      block "leitura parcial sem leitura completa fresca" "leitura parcial de '$REQUESTED_FILE' sem leitura completa fresca dele nesta sessão. Leia o arquivo inteiro primeiro. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi

  # Ler um artefato declarado com fluxo=sim (peca 2) sempre pergunta se
  # precisa escrever ali -- nunca guarda lembranca de pergunta anterior;
  # cada leitura e um evento novo. Caminho comparado relativo ao cwd,
  # mesma regra da secao 2. Escopo declarado em escopo-ignorado: nunca
  # casa artefato (lib/convencao.sh), entao nunca pergunta.
  CWD_LEITURA=$(normalize_path "$(hook_cwd)")
  CAMINHO_REL_FLUXO="${REQUESTED_FILE#$CWD_LEITURA/}"
  MATCH_FLUXO=$(artefato_casar_caminho "$CAMINHO_REL_FLUXO")
  if [[ -n "$MATCH_FLUXO" ]]; then
    read -r ART_ID_FLUXO ART_ESCOPO_FLUXO <<< "$MATCH_FLUXO"
    if [[ "$(convencao_campo "$(artefato_linha_por_id "$ART_ID_FLUXO")" "fluxo")" == "sim" ]]; then
      block "fluxo" "lendo $CAMINHO_REL_FLUXO (fluxo=sim). Precisa escrever aqui? Se sim, escreva antes; se não, diga por que e use AUTORIZO-TRAVA: <motivo>."
    fi
  fi

  exit 0
fi

if [[ -n "$UNREAD_DOC" ]]; then
  block "Bloqueado: leitura manual obrigatória ainda não feita ('$UNREAD_DOC') -- o arquivo de instruções do projeto exige isso antes de qualquer outra coisa, não só antes de código. Leia (via Read) os documentos da lista antes de usar '$TOOL_NAME'. LEMBRETE PRA QUEM ESTÁ CONDUZINDO A IA: isso trava de verdade, sem negociação -- a IA deve te contar isso, em poucas palavras, e nunca tentar destravar sozinha. Só você decide se é engano (com AUTORIZO-TRAVA: <motivo>, digitado por você, nunca pela IA)."
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 1b -- padroes declarados sobre comando de terminal (peca 5,
# superficie=comando). Roda pra TODA ferramenta que aceite
# tool_input.command -- reconhecida pelo proprio campo existir, nunca
# por lista fixa de nome de ferramenta. Qual comando e proibido, ou so
# pede confirmacao (acao=perguntar), e sempre declaracao do projeto
# hospedeiro -- nenhum comando citado aqui.
# ===================================================================
(
[[ -z "$COMMAND" ]] && exit 0

# Pasta onde o comando roda -- usada por valor=@git-status-limpo (ex.:
# exigir pasta limpa ao abrir PR, decisions/0063).
CONVENCAO_CWD=$(normalize_path "$(hook_cwd)")
export CONVENCAO_CWD

while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  padrao_checar "$PADRAO_ID" "$COMMAND" && continue
  PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
  MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
  [[ -z "$MOTIVO" ]] && MOTIVO="este comando bate com o padrão '$PADRAO_ID', declarado no arquivo de instruções do projeto."
  if [[ "$(padrao_campo "$PADRAO_LINHA" "acao")" == "perguntar" ]]; then
    is_authorized && continue
    jq -n --arg reason "$MOTIVO" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "ask",
        permissionDecisionReason: $reason
      }
    }'
    exit 0
  fi
  padrao_aplicar "$PADRAO_ID" "$COMMAND" && continue
  if padrao_absoluto "$PADRAO_ID"; then
    block "padrão '$PADRAO_ID'" "$MOTIVO Sem exceção, não é autorizável."
  else
    block "padrão '$PADRAO_ID'" "$MOTIVO Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done < <(padrao_ids_por_superficie "comando")

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 2 -- seguranca de edicao (pecas 2-7), so Write/Edit --
# equivalente ao antigo pre_edit_safety.sh.
# ===================================================================
if [[ "$TOOL_NAME" == "Write" || "$TOOL_NAME" == "Edit" ]]; then
(
FILE_PATH=$(normalize_path "$(hook_file_path)")
CWD=$(normalize_path "$(hook_cwd)")
TRANSCRIPT=$(hook_transcript_path)

REL_PATH="${FILE_PATH#$CWD/}"
ARTEFATO_ID=""
ARTEFATO_ESCOPO=""
if [[ -n "$FILE_PATH" ]]; then
  ARTEFATO_MATCH=$(artefato_casar_caminho "$REL_PATH")
  [[ -n "$ARTEFATO_MATCH" ]] && read -r ARTEFATO_ID ARTEFATO_ESCOPO <<< "$ARTEFATO_MATCH"
fi

NEW_CONTENT=""
if [[ "$TOOL_NAME" == "Write" ]]; then
  NEW_CONTENT=$(hook_new_content)
elif [[ "$TOOL_NAME" == "Edit" ]]; then
  NEW_CONTENT=$(hook_new_string)
fi
NEW_FRAGMENT="$NEW_CONTENT"

# Itens absolutos (10/11, 17-bloqueio) rodam SEMPRE, antes do portão
# geral de AUTORIZO-TRAVA abaixo -- nenhum deles pode ser pulado só
# porque a trava geral está liberada, inclusive os marcados "sem
# exceção, não é autorizável" (ver decisions/0050).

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
      PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
      if padrao_absoluto "$PADRAO_ID"; then
        block "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-este texto viola o padrão '$PADRAO_ID' (tipo=$PADRAO_TIPO), declarado no arquivo de instruções.} Sem exceção, não é autorizável."
      else
        block "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-este texto viola o padrão '$PADRAO_ID' (tipo=$PADRAO_TIPO), declarado no arquivo de instruções.} Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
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

# 2) Escrever fora da pasta de trabalho exigida (peca 10, worktree:
# obrigatoria) -- sem declaracao, nao aciona.
WT_GLOB=$(worktree_obrigatoria_glob)
if [[ -n "$WT_GLOB" && -n "$FILE_PATH" ]] && ! convencao_caminho_bate_glob "$CWD" "$WT_GLOB" && ! is_internal_tooling_path "$FILE_PATH"; then
  block "worktree" "escrita fora de uma pasta de trabalho separada (worktree), exigida no arquivo de instruções. Se isso for intencional, use AUTORIZO-TRAVA: <motivo>."
fi

# 3) Leitura manual obrigatória antes de qualquer código.
if ! is_internal_tooling_path "$FILE_PATH"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block "leitura obrigatória" "leitura manual obrigatória ainda não feita ou desatualizada ('$UNREAD_DOC') -- nenhum código antes disso. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 4) Citacao exige leitura (peca 5, tipo=citacao-exige-leitura,
# superficie=edicao): toda referencia no texto novo que bate com valor=
# (regex declarada pelo projeto) precisa ter sido lida por inteiro, de
# forma fresca, nesta sessao. Procura a leitura pelo caminho resolvido
# (pasta do arquivo editado, pasta de trabalho, caminho como escrito) e,
# por fim, por qualquer arquivo lido com o mesmo nome. Heuristica --
# autorizavel.
if [[ -n "$NEW_FRAGMENT" && -n "$FILE_PATH" ]]; then
  while IFS= read -r PADRAO_ID; do
    [[ -z "$PADRAO_ID" ]] && continue
    PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
    [[ "$(convencao_campo "$PADRAO_LINHA" "tipo")" == "citacao-exige-leitura" ]] || continue
    PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
    if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$REL_PATH" "$PADRAO_GLOB"; then
      continue
    fi
    REGEX_CITACAO=$(convencao_campo "$PADRAO_LINHA" "valor")
    [[ -z "$REGEX_CITACAO" ]] && continue
    SELF_BASE=$(basename "$FILE_PATH")
    while IFS= read -r CITADO; do
      [[ -z "$CITADO" ]] && continue
      CITADO_BASE=$(basename "$CITADO")
      [[ "$CITADO_BASE" == "$SELF_BASE" ]] && continue
      FRESCO=false
      for CANDIDATO in "$(resolve_path_string "$(dirname "$FILE_PATH")" "$CITADO")" "$(resolve_path_string "$CWD" "$CITADO")" "$CITADO"; do
        [[ -z "$CANDIDATO" ]] && continue
        synthesis_fresh_bytes "leitura_bytes.$(path_key "$CANDIDATO")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR" && { FRESCO=true; break; }
      done
      if ! $FRESCO; then
        SUFIXO="/$(path_key "$CITADO_BASE")"
        while IFS= read -r CHAVE; do
          [[ -z "$CHAVE" ]] && continue
          synthesis_fresh_bytes "$CHAVE" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR" && { FRESCO=true; break; }
        done < <(jq -r --arg s "$SUFIXO" '.fatos | keys[] | select(startswith("leitura_bytes.") and endswith($s))' "$SYNTHESIS_FILE" 2>/dev/null)
      fi
      if ! $FRESCO; then
        PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
        block "citação sem leitura fresca" "${PADRAO_MOTIVO:-este texto cita '$CITADO', sem leitura completa e fresca dele nesta sessão (padrão '$PADRAO_ID', declarado no arquivo de instruções).} Releia '$CITADO' antes, ou, se a citação não depende do conteúdo dele, use AUTORIZO-TRAVA: <motivo>."
      fi
    done < <(echo "$NEW_FRAGMENT" | grep -oE -- "$REGEX_CITACAO" | sort -u)
  done < <(padrao_ids_por_superficie "edicao")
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
    OLD_TEXT_SYNC=$(hook_old_string)
  fi
  SINCRONIA_PENDENTE=$(sincronia_pendentes_para_arquivo "$REL_PATH" "$OLD_TEXT_SYNC" "$NEW_CONTENT" | head -n 1)
  if [[ -n "$SINCRONIA_PENDENTE" ]]; then
    block "sincronia" "esta edição muda o estado de $FILE_PATH, mas '$SINCRONIA_PENDENTE' ainda não foi tocado nesta sessão -- precisa acompanhar junto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 12) Padrao declarado so pra arquivo ainda nunca versionado (peca 5,
# superficie=edicao-nao-versionado) -- quais palavras contam e sempre
# declaracao do projeto hospedeiro.
if [[ -n "$NEW_FRAGMENT" && -n "$FILE_PATH" ]] && git -C "$CWD" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  HAS_HISTORY=$(git -C "$CWD" log --oneline -- "$FILE_PATH" 2>/dev/null | head -n 1)
  if [[ -z "$HAS_HISTORY" ]]; then
    while IFS= read -r PADRAO_ID; do
      [[ -z "$PADRAO_ID" ]] && continue
      PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
      PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
      if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$REL_PATH" "$PADRAO_GLOB"; then
        continue
      fi
      if ! padrao_checar "$PADRAO_ID" "$NEW_FRAGMENT"; then
        PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
        block "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-$FILE_PATH nunca foi versionado e este texto viola o padrão '$PADRAO_ID', declarado no arquivo de instruções.} Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
      fi
    done < <(padrao_ids_por_superficie "edicao-nao-versionado")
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

# 18) Conteudo repetido entre documentos do mesmo escopo -- julgamento
# de verdade, feito pelo gancho tipo "agent" ligado a Write|Edit no
# settings.json (decisions/0060), nunca por script nem por subagente
# chamado a mando de gancho. Nada a checar aqui.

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
CWD=$(hook_cwd)
TRANSCRIPT=$(hook_transcript_path)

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

# Padrao declarado so pra arquivo novo neste commit (peca 5,
# superficie=commit-diff-novo).
NEW_FILES=$(git -C "$CWD" diff --cached --name-only --diff-filter=A 2>/dev/null)
for f in $NEW_FILES; do
  CONTENT_NOVO=$(git -C "$CWD" show ":$f" 2>/dev/null)
  while IFS= read -r PADRAO_ID; do
    [[ -z "$PADRAO_ID" ]] && continue
    PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
    PADRAO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
    if [[ -n "$PADRAO_GLOB" ]] && ! convencao_caminho_bate_glob "$f" "$PADRAO_GLOB"; then
      continue
    fi
    if ! padrao_checar "$PADRAO_ID" "$CONTENT_NOVO"; then
      PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
      block "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-$f é arquivo novo e viola o padrão '$PADRAO_ID', declarado no arquivo de instruções.} Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  done < <(padrao_ids_por_superficie "commit-diff-novo")
done

if [[ -f "$EDIT_LOG" ]]; then
  VIOLACAO_ULTIMO=$(artefato_ultimo_violacoes_em_log "$EDIT_LOG" | head -n 1)
  if [[ -n "$VIOLACAO_ULTIMO" ]]; then
    read -r ID_ULTIMO ID_ENTRADA CAMINHO_ENTRADA <<< "$VIOLACAO_ULTIMO"
    block "último do escopo" "'$ID_ULTIMO' já tinha sido tocado nesta sessão quando '$ID_ENTRADA' ($CAMINHO_ENTRADA) foi editado depois, no mesmo escopo -- '$ID_ULTIMO' é marcado como o último artefato do escopo (ultimo-do-escopo=sim), deveria ser sempre a última coisa tocada. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# Arquivo que, quando muda num commit, exige outro arquivo mudando
# junto (peca 5, tipo=exige-companheiro: caminho= e o arquivo vigiado;
# valor= e a lista, separada por virgula, de globs dos companheiros
# aceitos). Qual arquivo e vigiado e sempre declaracao do projeto.
while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
  [[ "$(convencao_campo "$PADRAO_LINHA" "tipo")" == "exige-companheiro" ]] || continue
  VIGIADO_GLOB=$(convencao_campo "$PADRAO_LINHA" "caminho")
  COMPANHEIROS=$(convencao_campo "$PADRAO_LINHA" "valor")
  [[ -z "$VIGIADO_GLOB" || -z "$COMPANHEIROS" ]] && continue
  VIGIADO=""
  for f in $STAGED_FILES; do convencao_caminho_bate_glob "$f" "$VIGIADO_GLOB" && { VIGIADO="$f"; break; }; done
  [[ -z "$VIGIADO" ]] && continue
  TEM_COMPANHEIRO=false
  for f in $STAGED_FILES; do
    [[ "$f" == "$VIGIADO" ]] && continue
    while IFS= read -r GLOB_C; do
      [[ -z "$GLOB_C" ]] && continue
      convencao_caminho_bate_glob "$f" "$GLOB_C" && { TEM_COMPANHEIRO=true; break; }
    done < <(echo "$COMPANHEIROS" | tr ',' '\n')
    $TEM_COMPANHEIRO && break
  done
  if ! $TEM_COMPANHEIRO; then
    PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
    block "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-$VIGIADO mudou neste commit sem nenhum arquivo companheiro ($COMPANHEIROS) mudando junto, como declarado no arquivo de instruções.} Se já confirmou que não precisa, use AUTORIZO-TRAVA: <motivo>."
  fi
done < <(padrao_ids_por_superficie "commit-diff")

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
CWD=$(normalize_path "$(hook_cwd)")
TRANSCRIPT=$(hook_transcript_path)

if ! echo "$COMMAND" | grep -Eq '\bgit\b|\bgh\b'; then
  exit 0
fi

BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null)
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")
BRANCH_ESTAVEL=$(branch_do_papel "estavel")

IS_REWRITE=false
comando_reescreve_historico "$COMMAND" && IS_REWRITE=true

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
    block "commit direto em branch protegida" "commit novo direto em '$BRANCH' (branch protegida) não é permitido -- AUTORIZO-TRAVA não libera isso, de propósito. '$BRANCH' só recebe conteúdo por 'git merge --no-ff', nunca por 'git commit' direto (branch protegida, declarada no arquivo de instruções). Se for mesmo necessário, só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>."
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

# Remocao manual de worktree: roda o que o projeto declarou pra antes
# de remover (peca 10, worktree: antes-de-remover) -- mesmo cuidado do
# evento nativo WorktreeRemove (worktree_remove_cleanup.sh).
if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+remove\b'; then
  WT_PATH=$(echo "$COMMAND" | sed -E 's#.*worktree[[:space:]]+remove[[:space:]]+##' | awk '{print $1}')
  if [[ "$WT_PATH" == /* ]]; then FULL_WT_PATH="$WT_PATH"; else FULL_WT_PATH="${CWD}/${WT_PATH}"; fi
  worktree_rodar_antes_de_remover "$FULL_WT_PATH" >/dev/null
fi

if is_authorized; then
  log_override "dispatch_pretooluse:git_rules" "$(authorized_reason)"
  exit 0
fi

# Investigar antes de reescrever (peca 8, reescrita-exige-investigacao:)
# -- confere no registro de comandos desta sessao, nunca na conversa.
REGEX_INVESTIGACAO=$(regra_git_campo "reescrita-exige-investigacao" "regex")
if $IS_REWRITE && [[ -n "$REGEX_INVESTIGACAO" ]]; then
  if ! grep -Eq -- "$REGEX_INVESTIGACAO" "$BASH_COMMAND_LOG" 2>/dev/null; then
    block "investigar antes de reescrever" "antes de reescrever histórico, confira o estado real primeiro (comando que bata com '$REGEX_INVESTIGACAO', declarado no arquivo de instruções). Se já conferiu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

WT_GLOB=$(worktree_obrigatoria_glob)
if [[ -n "$WT_GLOB" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+(checkout|switch)\b' && ! convencao_caminho_bate_glob "$CWD" "$WT_GLOB"; then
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
if ! comando_tem_segmento 'gh[[:space:]]+pr[[:space:]]+create\b' "$COMMAND"; then
  exit 0
fi

if is_authorized; then
  log_override "dispatch_pretooluse:pr_review" "$(authorized_reason)"
  exit 0
fi

if [[ "$(regra_git_campo "pr-exige-revisao")" == "sim" && -s "$EDIT_LOG" ]]; then
  LAST_EDIT=$(tail -n 1 "$EDIT_LOG" | awk '{print $1}')
  if [[ ! -s "$PR_REVIEW_LOG" ]]; then
    block "revisão de PR faltando" "nenhuma revisão de PR (comando /revisar-pr) registrada nesta sessão -- rode /revisar-pr antes de abrir o PR. Se já revisou de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
  LAST_REVIEW=$(tail -n 1 "$PR_REVIEW_LOG" | awk '{print $1}')
  if [[ "$LAST_REVIEW" < "$LAST_EDIT" ]]; then
    block "revisão de PR desatualizada" "a última revisão de PR (/revisar-pr) é anterior à última edição desta tarefa -- algo mudou depois da revisão. Rode /revisar-pr de novo, ou, se a mudança não afeta o que os revisores checam, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# --body-file le o arquivo de verdade, resolvendo caminho relativo
# contra o cwd do proprio comando (resolve_path_string, lib/common.sh)
# -- decisions/0059. Sem --body nem --body-file, nao ha corpo nenhum pra
# seguir o modelo: bloqueia igual a corpo fora do modelo.
CWD_PR=$(normalize_path "$(hook_cwd)")
SOURCE_TEXT=""
if echo "$COMMAND" | grep -Eq -- '--body-file\b'; then
  BODY_FILE_RAW=$(echo "$COMMAND" | sed -E 's/.*--body-file[[:space:]]+//' | awk '{print $1}')
  BODY_FILE_RAW="${BODY_FILE_RAW%\"}"; BODY_FILE_RAW="${BODY_FILE_RAW#\"}"
  BODY_FILE_RAW="${BODY_FILE_RAW%\'}"; BODY_FILE_RAW="${BODY_FILE_RAW#\'}"
  if [[ "$BODY_FILE_RAW" == /* || "$BODY_FILE_RAW" =~ ^[A-Za-z]:/ ]]; then
    BODY_FILE_PATH="$BODY_FILE_RAW"
  else
    BODY_FILE_PATH=$(resolve_path_string "$CWD_PR" "$BODY_FILE_RAW")
  fi
  if [[ ! -f "$BODY_FILE_PATH" ]]; then
    block "corpo do PR (arquivo) não encontrado" "o comando usa --body-file apontando pra '$BODY_FILE_RAW', mas nenhum arquivo foi encontrado em '$BODY_FILE_PATH' -- sem conseguir ler o conteúdo, não dá pra confirmar se segue o modelo do projeto (.github/pull_request_template.md). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  SOURCE_TEXT=$(cat "$BODY_FILE_PATH")
elif echo "$COMMAND" | grep -Eq -- '--body\b'; then
  SOURCE_TEXT="$COMMAND"
else
  block "corpo do PR ausente" "o comando 'gh pr create' não usa --body nem --body-file -- sem corpo nenhum, não tem como seguir o modelo do projeto (.github/pull_request_template.md). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

# Secoes exigidas lidas do modelo de PR do proprio projeto (linhas
# "## " de .github/pull_request_template.md, convencao do GitHub) --
# nunca uma lista fixa aqui. Sem modelo, nao ha o que conferir.
MODELO_PR="$(git -C "$CWD_PR" rev-parse --show-toplevel 2>/dev/null)/.github/pull_request_template.md"
# Sem modelo proprio do projeto, vale o do modulo, lido da pasta dele
# (o projeto chama o modulo, nada copiado -- decisions/0066).
[[ -f "$MODELO_PR" ]] || MODELO_PR="$(cd "$(dirname "$0")/../.." && pwd)/.github/pull_request_template.md"
if [[ -f "$MODELO_PR" ]]; then
  while IFS= read -r heading; do
    heading="${heading%$'\r'}"
    [[ -z "$heading" ]] && continue
    if ! echo "$SOURCE_TEXT" | grep -qF -- "$heading"; then
      block "corpo do PR fora do modelo" "o corpo do PR não segue o modelo do projeto ($MODELO_PR) -- falta a seção '$heading'. Reescreva o corpo com todas as seções do modelo. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  done < <(grep -E '^## ' "$MODELO_PR")
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

(
CWD=$(normalize_path "$(hook_cwd)")

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0

if is_authorized; then
  log_override "dispatch_pretooluse:preview" "$(authorized_reason)"
  exit 0
fi

# Antes de rodar o comando declarado (peca 2, artefato comando=), cada
# escopo com arquivo alterado que cai num artefato-catalogo ("/**")
# precisa ter pelo menos um dos artefatos de depende-de= desse comando
# tocado nesta sessao, no mesmo escopo. Sem depende-de= declarado, nada
# a conferir.
CMD_PAIS=$(artefato_campo "$(artefato_linha_por_id "$CMD_ID")" "depende-de")
if [[ -n "$CMD_PAIS" ]]; then
  ESCOPOS_ALTERADOS=$(
    git -C "$CWD" status --porcelain --untracked-files=all 2>/dev/null | awk '{print $NF}' |
    while IFS= read -r caminho; do
      [[ -z "$caminho" ]] && continue
      match=$(artefato_casar_caminho "$caminho")
      [[ -z "$match" ]] && continue
      read -r id escopo <<< "$match"
      modelo=$(artefato_campo "$(artefato_linha_por_id "$id")" "caminho")
      [[ "$modelo" == *'/**' ]] || continue
      echo "$escopo"
    done | sort -u
  )
  for ESCOPO_ALT in $ESCOPOS_ALTERADOS; do
    ALGUM_PAI=false
    while IFS= read -r PAI; do
      [[ -z "$PAI" ]] && continue
      [[ -n "$(synthesis_age "edicao.${ESCOPO_ALT}.${PAI}")" ]] && { ALGUM_PAI=true; break; }
    done < <(echo "$CMD_PAIS" | tr ',' '\n')
    if ! $ALGUM_PAI; then
      block "documentação antes do teste" "o escopo '$ESCOPO_ALT' tem arquivo alterado, mas nenhum de '$CMD_PAIS' (depende-de= do comando '$CMD_ID', declarado no arquivo de instruções) foi tocado nesta sessão nesse escopo. Se a mudança realmente não precisa disso, use AUTORIZO-TRAVA: <motivo>; senão, escreva antes de rodar."
    fi
  done
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC
fi

exit 0
