#!/bin/bash
# pre_edit_safety.sh -- evento: PreToolUse, filtro: Write|Edit

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

TOOL_NAME=$(hook_tool_name)
FILE_PATH=$(normalize_path "$(hook_file_path)")
CWD=$(normalize_path "$(hook_cwd)")
TRANSCRIPT=$(hook_transcript_path)

# 0) Documento imutável -- padrão absoluto=sim (.claude/regras-locais.md).
# Roda antes do AUTORIZO-TRAVA abaixo: só assim "nenhuma exceção" vale.
if [[ -n "$FILE_PATH" ]]; then
  for PADRAO_ID0 in $(padrao_ids_por_superficie "edicao-bloqueio-absoluto"); do
    PADRAO_LINHA0=$(padrao_linha_por_id "$PADRAO_ID0")
    PADRAO_GLOB0=$(convencao_campo "$PADRAO_LINHA0" "caminho")
    if [[ -n "$PADRAO_GLOB0" ]] && convencao_caminho_bate_glob "$FILE_PATH" "$PADRAO_GLOB0" && ! padrao_aplicar "$PADRAO_ID0" "x"; then
      block "documento imutável" "'$PADRAO_ID0' marca $FILE_PATH como imutável -- nenhuma exceção, nem AUTORIZO-TRAVA. Ajuste nasce em outro documento, nunca reescrevendo este."
    fi
  done
fi

if is_authorized; then
  log_override "pre_edit_safety" "$(authorized_reason)"
  exit 0
fi

# 1) Reler antes de editar, ou de sobrescrever um arquivo que já
# existe (não se aplica a Write de arquivo novo -- nada pra reler
# ainda). Frescor medido por tokens estimados de conversa desde a
# última leitura completa (ver decisions/0023) -- nenhuma leitura vale
# pra sempre, a pergunta é sempre "ainda está fresco?". Duas
# mensagens distintas: nunca lido (mais grave, sem rastro nenhum) e
# lido mas não fresco (já leu, só precisa confirmar de novo).
if [[ -n "$FILE_PATH" ]] && { [[ "$TOOL_NAME" == "Edit" ]] || { [[ "$TOOL_NAME" == "Write" ]] && [[ -f "$FILE_PATH" ]]; }; }; then
  if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$FILE_PATH")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
    if [[ -n "$(synthesis_get_bytes "leitura_bytes.$(path_key "$FILE_PATH")")" ]]; then
      block "releitura" "$FILE_PATH foi lido nesta sessão, mas não está fresco o bastante -- pode estar desatualizado na memória. Releia antes de editar/sobrescrever, ou use AUTORIZO-TRAVA: <motivo>."
    else
      block "releitura" "não encontrei rastro de que $FILE_PATH foi lido (via Read) nesta sessão antes desta edição/escrita. Se já leu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 2) Escrever fora de uma worktree -- não se aplica ao módulo de
# conformidade nem ao resto da ferramenta interna (ver
# INTERNAL_TOOLING_PATHS/is_internal_tooling_path em lib/common.sh):
# esses arquivos são sempre editados direto na pasta principal, nunca
# numa worktree de tarefa -- uma worktree só os recebe por atalho de
# pasta (ensure_worktree_links), nunca os cria.
if [[ -n "$FILE_PATH" && "$CWD" != *"/.claude/worktrees/"* ]] && ! is_internal_tooling_path "$FILE_PATH"; then
  block "worktree" "escrita fora de uma worktree própria. Se isso for intencional, use AUTORIZO-TRAVA: <motivo>."
fi

# 3) Leitura manual obrigatória antes de qualquer código -- Portão pro
# Passo 2 do "Fluxo completo de uma tarefa": "nenhuma linha de código
# escrita antes disso, e a leitura obrigatória já feita de verdade".
# Só os documentos que o projeto hospedeiro define como obrigatórios
# entram aqui (ver lib/common.sh, first_unread_mandatory_doc). Não se
# aplica ao módulo de conformidade/ferramenta interna -- mesmo motivo
# do item 2.
if ! is_internal_tooling_path "$FILE_PATH"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block "leitura obrigatória" "leitura manual obrigatória ainda não feita ou desatualizada ('$UNREAD_DOC') -- nenhum código antes disso. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 4) Não concluir a partir do que já chegou carregado -- confirmar
# antes de escrever a correção, não depois. Se o texto novo cita outro
# documento .md (por nome, não a própria edição em si), esse documento
# precisa ter sido lido por completo (via Read) nesta sessão, dentro
# da janela de frescor por tokens (decisions/0023) -- não em qualquer
# ponto do histórico da sessão inteira. Heurística, com falso positivo
# possível (citar um nome não é sempre "depender" da convenção dele) --
# por isso autorizável.
NEW_CONTENT=""
if [[ "$TOOL_NAME" == "Write" ]]; then
  NEW_CONTENT=$(hook_new_content)
elif [[ "$TOOL_NAME" == "Edit" ]]; then
  NEW_CONTENT=$(hook_new_string)
fi
if [[ -n "$NEW_CONTENT" ]]; then
  CITED_FILES=$(echo "$NEW_CONTENT" | grep -oE '[A-Za-z0-9_./-]+\.md' | sort -u)
  SELF_BASENAME=$(basename "$FILE_PATH" 2>/dev/null)
  for cited in $CITED_FILES; do
    cited_base=$(basename "$cited")
    [[ "$cited_base" == "$SELF_BASENAME" ]] && continue
    if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$cited_base")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
      if [[ -n "$(synthesis_get_bytes "leitura_bytes.$(path_key "$cited_base")")" ]]; then
        block "citação sem leitura fresca" "este texto cita '$cited', que já foi lido nesta sessão, mas não está fresco o bastante -- pode estar desatualizado na memória, não confirmado agora. Releia '$cited' de novo antes, ou use AUTORIZO-TRAVA: <motivo>."
      else
        block "citação sem leitura" "este texto cita '$cited' mas não encontrei rastro de leitura completa (via Read) dele nesta sessão. Releia '$cited' antes, ou, se já leu de outro jeito (ou a citação não depende do conteúdo dele), use AUTORIZO-TRAVA: <motivo>."
      fi
    fi
  done
fi

# 5/6/7/8) Ordem entre artefatos, último-do-escopo, sincronia com doc
# geral -- tudo vem de .claude/regras-locais.md, nenhum nome fixo aqui.
# "_template" é a única exceção reconhecida (molde, não escopo real).
# Releitura do próprio artefato já é o item 1 acima, não repetido aqui.
CAMINHO_REL=""
[[ -n "$FILE_PATH" ]] && CAMINHO_REL=$(echo "$FILE_PATH" | grep -oE 'modulos/.*$')
if [[ -n "$CAMINHO_REL" ]]; then
  MATCH=$(artefato_casar_caminho "$CAMINHO_REL")
  if [[ -n "$MATCH" ]]; then
    read -r ART_ID ART_ESCOPO <<< "$MATCH"
    if [[ "$ART_ESCOPO" != "_template" ]]; then
      # Leitura (depende-de=): mecânico, só trava se não leu.
      PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$CAMINHO_REL" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR")
      if [[ -n "$PAI_NAO_FRESCO" ]]; then
        read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
        block "ordem de escrita" "sem leitura fresca de $PAI_CAMINHO. Releia antes, ou AUTORIZO-TRAVA: <motivo>."
      fi

      ID_ULTIMO_VIOLADO=$(artefato_ultimo_do_escopo_violado "$CAMINHO_REL")
      if [[ -n "$ID_ULTIMO_VIOLADO" ]]; then
        block "ordem de escrita" "'$ID_ULTIMO_VIOLADO' (último do escopo) já foi tocado -- nada vem depois dele. AUTORIZO-TRAVA: <motivo> se for engano."
      fi

      if [[ "$TOOL_NAME" == "Write" ]]; then
        OLD_TEXTO_SINC=""
        [[ -f "$FILE_PATH" ]] && OLD_TEXTO_SINC=$(cat "$FILE_PATH" 2>/dev/null)
      elif [[ "$TOOL_NAME" == "Edit" ]]; then
        OLD_TEXTO_SINC=$(hook_old_string)
      else
        OLD_TEXTO_SINC=""
      fi
      while IFS= read -r DESTINO_PENDENTE; do
        [[ -z "$DESTINO_PENDENTE" ]] && continue
        block "sincronia pendente" "$CAMINHO_REL muda de estado, mas $DESTINO_PENDENTE não foi tocado ainda. AUTORIZO-TRAVA: <motivo> se for engano."
      done < <(sincronia_pendentes_para_arquivo "$CAMINHO_REL" "$OLD_TEXTO_SINC" "$NEW_CONTENT")
    fi
  fi
fi

# Fragmento de texto novo desta edição -- reaproveita o mesmo cálculo
# do item 4 acima (Write -> content inteiro; Edit -> só new_string,
# porque no momento do PreToolUse o arquivo em disco ainda tem o
# conteúdo ANTIGO).
NEW_FRAGMENT="$NEW_CONTENT"

# 9) Nunca usar emoji em nada escrito no projeto.
if [[ -n "$NEW_FRAGMENT" ]] && echo "$NEW_FRAGMENT" | has_emoji; then
  block "emoji" "encontrei um emoji neste texto -- regra geral: nunca usar emojis em nada escrito neste projeto (código, docs, commits, chat). Sem exceção, não é autorizável."
fi

# 10) Pureza de esquema de dado (sem campo description/example).
if [[ -n "$NEW_FRAGMENT" ]]; then
  if [[ "$FILE_PATH" == *"/schemas/"*".json" ]]; then
    if echo "$NEW_FRAGMENT" | grep -Eq '"description"|"example"'; then
      block "esquema puro" "este esquema tem campo 'description' ou 'example' -- esquema de dado carrega só dado puro. Sem exceção, não é autorizável."
    fi
  elif [[ "$FILE_PATH" == *.md ]]; then
    if echo "$NEW_FRAGMENT" | schema_block_impure; then
      block "esquema puro" "este texto tem um bloco de esquema embutido (\`\`\`yaml ou \`\`\`json) com campo 'description' ou 'example' -- esquema de dado carrega só dado puro, mesmo embutido num documento. Sem exceção, não é autorizável."
    fi
  fi
fi

# 11) Linha de Licença em tabela de cabeçalho ("Campo | Valor").
if [[ -n "$NEW_FRAGMENT" && "$FILE_PATH" == *.md ]]; then
  if echo "$NEW_FRAGMENT" | grep -qE '^\s*\|?\s*Campo\s*\|\s*Valor' && ! echo "$NEW_FRAGMENT" | grep -qi 'Licen'; then
    block "licença" "este texto cria/reescreve uma tabela de cabeçalho ('Campo | Valor') sem linha de Licença. Se não for cabível pra este documento, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 12) "Antes e depois" em documento nunca versionado.
if [[ -n "$NEW_FRAGMENT" && "$FILE_PATH" == *.md ]] && git -C "$CWD" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  HAS_HISTORY=$(git -C "$CWD" log --oneline -- "$FILE_PATH" 2>/dev/null | head -n 1)
  if [[ -z "$HAS_HISTORY" ]] && echo "$NEW_FRAGMENT" | grep -Eiq 'era assim|ficou assim|antes:|anteriormente era|mudou de.*para'; then
    block "versionamento" "$FILE_PATH nunca foi versionado (sem commit no histórico) e este texto usa linguagem de 'antes e depois' -- o que está sendo implementado e nunca foi versionado não entra como correção. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 13) Achado sem registro -- editar código (não docs/, não schemas/,
# não decisions/) dentro de modulos/<mod>/ sem que pitfalls.md nem
# findings.md desse módulo tenham sido tocados nesta sessão nem uma
# vez sinaliza -- decidir se a implementação revelou um achado ou uma
# armadilha é julgamento de quem desenvolve, não fato mecânico, então
# isto nunca destrava sozinho.
if [[ -n "$FILE_PATH" && "$FILE_PATH" == *"/modulos/"* ]]; then
  MOD13=$(echo "$FILE_PATH" | sed -E 's#.*/modulos/([^/]+)/.*#\1#')
  IS_CODE13=false
  [[ "$FILE_PATH" == *"/modulos/$MOD13/"* && "$FILE_PATH" != *"/docs/"* && "$FILE_PATH" != *"/schemas/"* && "$FILE_PATH" != *"/decisions/"* ]] && IS_CODE13=true
  if [[ "$MOD13" != "_template" ]] && $IS_CODE13 && ! no_finding_confirmed; then
    if [[ -z "$(synthesis_age "edicao.${MOD13}.pitfalls")" && -z "$(synthesis_age "edicao.${MOD13}.findings")" ]]; then
      block "achado sem registro" "editando código em $MOD13 sem que pitfalls.md nem findings.md desse módulo tenham sido tocados nesta sessão -- confirme se a implementação revelou algum achado ou armadilha de ferramenta. Se revelou, registre antes de continuar; se não revelou nada, responda com a frase exata 'nada a registrar, confirmado'; se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 14/15) Escolha sem ADR -- editar modulos/<mod>/docs/ ou
# modulos/<mod>/schemas/ sem nenhuma ADR nova em modulos/<mod>/decisions/
# nesta sessão sinaliza.
if [[ -n "$FILE_PATH" && "$FILE_PATH" == *"/modulos/"* ]]; then
  MOD1415=$(echo "$FILE_PATH" | sed -E 's#.*/modulos/([^/]+)/.*#\1#')
  IS_DOCS1415=false; [[ "$FILE_PATH" == *"/modulos/$MOD1415/docs/"* ]] && IS_DOCS1415=true
  IS_SCHEMA1415=false; [[ "$FILE_PATH" == *"/modulos/$MOD1415/schemas/"* ]] && IS_SCHEMA1415=true
  if [[ "$MOD1415" != "_template" ]] && ( $IS_DOCS1415 || $IS_SCHEMA1415 ) && ! no_adr_confirmed; then
    if [[ -z "$(synthesis_age "edicao.${MOD1415}.decisions")" ]]; then
      SUBPASTA=${FILE_PATH#*"/modulos/$MOD1415/"}
      block "escolha sem ADR" "editando $SUBPASTA em $MOD1415 sem nenhuma ADR nova em modulos/$MOD1415/decisions/ nesta sessão -- confirme se esta mudança envolveu escolher entre alternativas reais. Se envolveu, escreva a ADR antes de continuar; se não envolveu, responda com a frase exata 'sem alternativas reais, confirmado'; se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 16) Tom pessoal -- julgamento real de agente, feito no settings.json
# (gancho tipo "agent", autocontido: julga o texto que já vem no
# próprio evento, sem precisar ler nenhum arquivo -- é a leitura de
# arquivo, não o julgamento em si, que falha em modo automático).
# Nada a checar aqui no gancho mecânico.

# 17) Artefato "só aponta" (so-ponteiro=sim, .claude/regras-locais.md).
if [[ -n "$NEW_FRAGMENT" && -n "$CAMINHO_REL" ]]; then
  MATCH17=$(artefato_casar_caminho "$CAMINHO_REL")
  if [[ -n "$MATCH17" ]]; then
    read -r ART_ID17 ART_ESCOPO17 <<< "$MATCH17"
    MODO_PONTEIRO=$(artefato_so_ponteiro_modo "$ART_ID17")
    if [[ -n "$MODO_PONTEIRO" ]] && linha_ponteiro_violada "$NEW_FRAGMENT"; then
      if [[ "$MODO_PONTEIRO" == "bloqueio" ]]; then
        block "só aponta" "'$ART_ID17' só aponta (link + frase curta). Linha longa sem link encontrada -- corrija, ou AUTORIZO-TRAVA: <motivo>."
      elif ! confirmation_confirmed "sem-duplicacao"; then
        block "só aponta" "'$ART_ID17' parece ter linha longa sem link. Se duplicação real, corrija; se não, responda 'sem duplicacao de conteudo, confirmado'; outro engano, AUTORIZO-TRAVA: <motivo>."
      fi
    fi
  fi
fi

exit 0
