#!/bin/bash
# pre_commit_hygiene.sh -- evento: PreToolUse, filtro: Bash(git commit *)

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

COMMAND=$(field '.tool_input.command')
CWD=$(field '.cwd')
TRANSCRIPT=$(field '.transcript_path')

# Auto-portão: confirma de novo que o comando é um "git commit" real,
# sem depender só do filtro "if" do settings.json (que falha aberto em
# comando composto ou com aspas aninhadas).
if ! echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+commit\b'; then
  exit 0
fi

# 1/12) Padrão exigido ou proibido na mensagem do commit (peça 5,
# superficie=commit-mensagem) -- mesma função central (padrao_aplicar)
# que pre_edit_safety.sh chama pra superficie "edicao", nunca uma
# cópia própria de regex. Cobre o trailer proibido (item 1 antigo) e a
# linguagem narrativa de investigação (item 12 antigo) -- cada um, uma
# declaração própria no arquivo de instruções, cada uma decidindo por
# si (campo absoluto=) se aceita AUTORIZO-TRAVA ou não -- peça 5 nunca
# decide isso por conta própria, nem presume que toda declaração é a
# mesma categoria.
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

# 2) Emoji em qualquer arquivo do commit -- fato de texto, sem exceção.
# Segunda conferência, no commit: pre_edit_safety.sh #9 já bloqueia
# isso no momento da própria edição (ver lá o motivo do LC_ALL).
if git -C "$CWD" diff --cached -U0 2>/dev/null | has_emoji; then
  block "emoji" "encontrei um emoji num arquivo que entraria neste commit."
fi

# 2b) Emoji na MENSAGEM do commit em si -- achado na releitura linha
# por linha do CLAUDE.md: "Nunca usar emojis em nada escrito neste
# projeto (código, docs, commits, chat)" cobre a mensagem do commit,
# não só o conteúdo dos arquivos alterados. A checagem acima (2) só
# olha o diff dos arquivos -- esta olha o comando "git commit" em si,
# onde o texto da mensagem aparece de verdade (-m "..." ou heredoc).
if echo "$COMMAND" | has_emoji; then
  block "emoji" "encontrei um emoji na própria mensagem do commit."
fi

# 3/3b/6) Padrão exigido ou proibido no conteúdo de cada arquivo staged
# (peça 5, superficie=commit-diff/esquema-embutido) -- mesmas funções
# centrais que pre_edit_safety.sh chama pra superficie "edicao", nunca
# uma cópia própria de regex. Cobre pureza de esquema (itens 3/3b
# antigos) e linha de Licença (item 6 antigo), cada um, uma declaração
# própria no arquivo de instruções -- cada uma decide por si (campo
# absoluto=) se aceita AUTORIZO-TRAVA, nunca as três tratadas como uma
# categoria só.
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

# A partir daqui: checagens heurísticas -- podem ser puladas com
# AUTORIZO-TRAVA: <motivo> na sua mensagem (ver hook
# user_prompt_submit.sh, que já confirmou a autorização antes deste
# script rodar).
if is_authorized; then
  log_override "pre_commit_hygiene" "$(authorized_reason)"
  exit 0
fi

# 4) Leitura obrigatória (os 6 de leitura manual -- ver
# first_unread_mandatory_doc em lib/common.sh pro motivo de não checar
# os 16 auto-importados aqui). Reforço: pre_edit_safety.sh já barra
# isso antes da primeira edição (Portão pro Passo 2); esta é a
# segunda conferência, no commit. Não se aplica a commit dentro do
# módulo de conformidade/ferramenta interna -- mesmo motivo já
# registrado em pre_mandatory_reading_guard.sh e pre_edit_safety.sh.
if ! is_internal_tooling_path "$CWD"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block "leitura obrigatória" "não encontrei rastro de leitura (via Read) de '$UNREAD_DOC' nesta sessão. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 5) Dependência entre artefatos (peça 2, depende-de=) -- segunda
# conferência, no commit: mesma função central que pre_edit_safety.sh
# chama no momento da própria edição, aqui chamada pra cada arquivo
# staged.
for f in $STAGED_FILES; do
  PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$f" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR")
  if [[ -n "$PAI_NAO_FRESCO" ]]; then
    read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
    block "ordem de escrita" "$f depende de '$PAI_ID' ($PAI_CAMINHO, declarado via depende-de= no arquivo de instruções), sem leitura fresca dele nesta sessão. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done

# 7) "Antes e depois" em documento novo (nunca versionado). Fora de
# escopo da generalização de peça 5 -- depende de histórico de
# versionamento (git log), eixo fora desta rodada (ver decisions do
# módulo).
NEW_DOCS=$(git -C "$CWD" diff --cached --name-only --diff-filter=A -- '*.md' 2>/dev/null)
if [[ -n "$NEW_DOCS" ]]; then
  for f in $NEW_DOCS; do
    if git -C "$CWD" show ":$f" 2>/dev/null | grep -Eiq 'era assim|ficou assim|antes:|anteriormente era|mudou de.*para'; then
      block "versionamento" "$f é documento novo mas usa linguagem de 'antes e depois'. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  done
fi

# 8) Último-do-escopo (peça 4, ultimo-do-escopo=sim) -- retrospectivo,
# via EDIT_LOG (ordem real desta sessão, já cronológica por ser log de
# append). Mesma primitiva de resolução (artefato_casar_caminho) que
# artefato_ultimo_do_escopo_violado usa no momento da própria edição
# -- os dois pontos de tempo continuam existindo porque checam fatos
# diferentes (estado agora x ordem completa da sessão no stage).
if [[ -f "$EDIT_LOG" ]]; then
  VIOLACAO_ULTIMO=$(artefato_ultimo_violacoes_em_log "$EDIT_LOG" | head -n 1)
  if [[ -n "$VIOLACAO_ULTIMO" ]]; then
    read -r ID_ULTIMO ID_ENTRADA CAMINHO_ENTRADA <<< "$VIOLACAO_ULTIMO"
    block "handoff por último" "'$ID_ULTIMO' já tinha sido tocado nesta sessão quando '$ID_ENTRADA' ($CAMINHO_ENTRADA) foi editado depois, no mesmo escopo -- '$ID_ULTIMO' é marcado como o último artefato do escopo (ultimo-do-escopo=sim), deveria ser sempre a última coisa tocada. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 9) Deriva entre o arquivo de instruções e o mecanismo que o aplica --
# checagem mecânica (lista de arquivo, não julgamento de conteúdo): se
# o arquivo de instruções muda neste commit sem nenhum arquivo de hook
# mudar junto, a regra nova (ou alterada) pode ter ficado só no texto,
# sem trava correspondente -- sinal de alerta, não certeza (nem toda
# mudança exige hook novo), por isso autorizável. Pathspec via
# instructions_file_relpath() (peça 1) -- antes fixo em
# '.claude/CLAUDE.md', bug confirmado por leitura: só batia se o
# arquivo de instruções estivesse exatamente nesse caminho.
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

# 10/11) Sincronia de estado (peça 6) -- segunda conferência, no
# commit: mesma função central que pre_edit_safety.sh chama no
# momento da própria edição, aqui comparando HEAD:$f (antes) com :$f
# (staged, depois) de cada arquivo do commit. Cobre tanto módulo novo
# sem sincronia (item 10 antigo, sem sinal=) quanto pendência raiz sem
# acompanhar (item 11 antigo, com sinal=) -- a mesma função resolve as
# duas, pela declaração de sincronia: que bate com cada arquivo.
for f in $STAGED_FILES; do
  OLD_SYNC=$(git -C "$CWD" show "HEAD:$f" 2>/dev/null)
  NEW_SYNC=$(git -C "$CWD" show ":$f" 2>/dev/null)
  SINCRONIA_PENDENTE=$(sincronia_pendentes_para_arquivo "$f" "$OLD_SYNC" "$NEW_SYNC" | head -n 1)
  if [[ -n "$SINCRONIA_PENDENTE" ]]; then
    block "sincronia" "$f muda de estado neste commit, mas '$SINCRONIA_PENDENTE' ainda não foi tocado nesta sessão -- precisa acompanhar junto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done

# 13) Portão de julgamento por contagem (peça 7, gatilho-contagem=) --
# conta, entre os arquivos staged, quantos batem com o template de
# cada portão tipo-contagem, agrupando por escopo; dispara pro(s)
# escopo(s) com contagem >= minimo=. Cobre o caso real "commit tocando
# mais de um arquivo em docs/decisions do mesmo módulo" (item 13
# antigo) -- julgamento genuíno, que nenhum script confirma sozinho.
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

exit 0
