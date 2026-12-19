#!/bin/bash
# pre_edit_safety.sh -- evento: PreToolUse, filtro: Write|Edit

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

TOOL_NAME=$(field '.tool_name')
FILE_PATH=$(normalize_path "$(field '.tool_input.file_path')")
CWD=$(normalize_path "$(field '.cwd')")
TRANSCRIPT=$(field '.transcript_path')

# Caminho relativo (à raiz do projeto hospedeiro, ou da worktree --
# mesma coisa do ponto de vista de quem declara um template de
# caminho) -- toda função de lib/convencao.sh (peças 2 a 7) trabalha
# com caminho relativo, nunca absoluto. Escopo e id do artefato cujo
# template bate com este arquivo (se houver), resolvidos uma única
# vez aqui -- reaproveitados pelos itens 6, 13/14-15/16 e 17 abaixo,
# nunca uma segunda chamada por item.
REL_PATH="${FILE_PATH#$CWD/}"
ARTEFATO_ID=""
ARTEFATO_ESCOPO=""
if [[ -n "$FILE_PATH" ]]; then
  ARTEFATO_MATCH=$(artefato_casar_caminho "$REL_PATH")
  [[ -n "$ARTEFATO_MATCH" ]] && read -r ARTEFATO_ID ARTEFATO_ESCOPO <<< "$ARTEFATO_MATCH"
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

# Fragmento de texto novo desta edição -- Write manda o arquivo
# inteiro (content), Edit manda só o trecho novo (new_string), porque
# no momento do PreToolUse o arquivo em disco ainda tem o conteúdo
# ANTIGO.
NEW_CONTENT=""
if [[ "$TOOL_NAME" == "Write" ]]; then
  NEW_CONTENT=$(field '.tool_input.content')
elif [[ "$TOOL_NAME" == "Edit" ]]; then
  NEW_CONTENT=$(field '.tool_input.new_string')
fi
NEW_FRAGMENT="$NEW_CONTENT"

# 4/5) Dependência entre artefatos (peça 2, depende-de=) -- declarada
# no arquivo de instruções do projeto hospedeiro, não mais por
# cascata fixa (concept.md -> architecture.md -> schemas/ ->
# implementação) nem por citação solta de nome de ".md" no texto
# novo. O mecanismo universal "qualquer .md citado por nome" (item 4
# antigo) é removido -- citação só importa quando o próprio arquivo
# editado é, ele mesmo, um artefato com depende-de declarado (peça
# 2): cada pai precisa de leitura fresca (por tokens, decisions/0023)
# antes desta edição.
if [[ -n "$FILE_PATH" ]]; then
  PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$REL_PATH" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR")
  if [[ -n "$PAI_NAO_FRESCO" ]]; then
    read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
    block "ordem de escrita" "editando $FILE_PATH, que depende de '$PAI_ID' ($PAI_CAMINHO, declarado via depende-de= no arquivo de instruções), sem leitura fresca dele nesta sessão. Releia $PAI_CAMINHO antes, ou use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 6) Último-do-escopo (peça 4, ultimo-do-escopo=sim) -- checagem de
# ORDEM: um artefato marcado como o último do escopo não pode ser
# seguido de outra edição no MESMO escopo. Escrever no próprio
# artefato marcado exige leitura fresca dele primeiro (reaproveita
# synthesis_fresh_bytes, já genérica).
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

# 7/8) Sincronia de estado (peça 6) -- um artefato, ao transicionar de
# "vazio" pra "não-vazio" (ou o contrário -- módulo novo, pendência
# aberta/fechada, conforme declarado via sincronia:), exige que o
# destino declarado (toca=) já tenha sido tocado nesta sessão. Única
# função central, chamada tanto aqui (old=disco atual/old_string, new=
# content/new_string) quanto por pre_commit_hygiene.sh (old=HEAD:$f,
# new=:$f) -- nunca duas cópias da mesma checagem.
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

# 9) Nunca usar emoji em nada escrito no projeto.
if [[ -n "$NEW_FRAGMENT" ]] && echo "$NEW_FRAGMENT" | has_emoji; then
  block "emoji" "encontrei um emoji neste texto -- regra geral: nunca usar emojis em nada escrito neste projeto (código, docs, commits, chat). Sem exceção, não é autorizável."
fi

# 10/11) Padrão exigido ou proibido (peça 5) -- declarado no arquivo
# de instruções do projeto hospedeiro (bloco "padroes"), nunca lista
# fixa aqui dentro. Superfície "edicao" cobre o fragmento novo desta
# própria edição (grep direto, via padrao_aplicar) -- cobre tanto
# pureza de esquema de arquivo .json puro (item 10 antigo, sempre
# absoluto=sim) quanto linha de Licença (item 11 antigo, sem
# absoluto=, aceita AUTORIZO-TRAVA), cada um uma declaração própria,
# decidindo por si a própria categoria. Superfície "esquema-embutido"
# usa schema_block_impure (mecânica, lib/common.sh), parametrizada
# pelo valor= de cada declaração, porque o recorte relevante (bloco
# cercado ```yaml/```json) não é um grep direto sobre o texto inteiro
# -- sempre absoluto, mesma categoria de hoje, sem variação por
# declaração. pre_commit_hygiene.sh chama as MESMAS funções, nas
# mesmas declarações, nunca uma cópia própria de regra.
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
      block "esquema puro" "este texto tem um bloco de esquema embutido (\`\`\`yaml ou \`\`\`json) que viola o padrão '$PADRAO_ID' -- esquema de dado carrega só dado puro, mesmo embutido num documento. Sem exceção, não é autorizável."
    fi
  done < <(padrao_ids_por_superficie "esquema-embutido")
fi

# 12) "Antes e depois" em documento nunca versionado. Fora de escopo
# da generalização de peça 5 -- depende de histórico de versionamento
# (git log), eixo fora desta rodada (ver decisions do módulo).
if [[ -n "$NEW_FRAGMENT" && "$FILE_PATH" == *.md ]] && git -C "$CWD" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  HAS_HISTORY=$(git -C "$CWD" log --oneline -- "$FILE_PATH" 2>/dev/null | head -n 1)
  if [[ -z "$HAS_HISTORY" ]] && echo "$NEW_FRAGMENT" | grep -Eiq 'era assim|ficou assim|antes:|anteriormente era|mudou de.*para'; then
    block "versionamento" "$FILE_PATH nunca foi versionado (sem commit no histórico) e este texto usa linguagem de 'antes e depois' -- o que está sendo implementado e nunca foi versionado não entra como correção. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 13/14-15/16) Portões de julgamento (peça 7) cujo gatilho é um
# caminho (gatilho=, nunca gatilho-contagem=, que só se aplica no
# commit -- ver pre_commit_hygiene.sh) -- declarados no arquivo de
# instruções. Vários podem disparar juntos na mesma edição (ao
# contrário de artefato, aqui não é "primeiro que bate vence"). Cada
# um: suprimido se salvo-se-tocado já foi tocado neste escopo; senão
# vira pergunta travada até a frase de confirmação exata (confirmacao=)
# chegar numa mensagem sua, ou AUTORIZO-TRAVA.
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

# 17) Ponteiro-só-aponta (peça 3) -- shape check mecânica
# (linha_ponteiro_violada, lib/common.sh: bullet sem link markdown e
# com mais de 200 caracteres), ativada só nos artefatos com
# so-ponteiro=sim (peça 2). Modo "bloqueio" (so-ponteiro-estrita=
# bloqueio): block() direto, sem pergunta. Modo "julgamento" (default
# -- ausência de so-ponteiro-estrita, preserva o comportamento
# judgment-gate de hoje): cruza com o portão de MESMO id (peça 7) --
# encontrado, vira pergunta/confirmação daquele portão; não
# encontrado, bloqueio direto citando a lacuna de configuração (falha
# fechada, nunca liberação silenciosa).
if [[ -n "$NEW_FRAGMENT" && -n "$ARTEFATO_ID" ]]; then
  MODO_PONTEIRO=$(artefato_so_ponteiro_modo "$ARTEFATO_ID")
  if [[ -n "$MODO_PONTEIRO" ]] && linha_ponteiro_violada "$NEW_FRAGMENT"; then
    if [[ "$MODO_PONTEIRO" == "bloqueio" ]]; then
      block "ponteiro só aponta" "'$ARTEFATO_ID' só deve apontar (link + frase curta), nunca descrever o que outro documento já diz -- encontrei uma linha de lista longa sem link markdown. Sem exceção, não é autorizável."
    else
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

exit 0
