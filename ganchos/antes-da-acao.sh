#!/bin/bash
# antes-da-acao.sh -- momento: antes de cada ação da IA (qualquer ação).
#
# Nenhuma peça (lib/convencao.sh) nem a lógica de regra abaixo conhece
# ferramenta de IA: cada dado da ação chega por entrada() e o tipo da
# ação por $ACAO (lib/common.sh), sempre pelo que o projeto declarou no
# bloco "chamada" (decisions/0066).
#
# Cada seção roda dentro de uma subshell -- um "exit" dentro dela
# (block(), lib/common.sh) só termina aquela seção; o despachante
# confere o código de saída logo depois e para na primeira que
# bloquear, propagando o código de saída a quem chamou o gancho: a
# primeira trava que bloqueia, bloqueia.
#
# Cobre tudo que roda antes de uma ação: o que cada assistente do
# módulo pode fazer (lista "pode:" do arquivo dele), leitura obrigatória, guarda de
# busca ampla, segurança de edição, pasta de tarefa (peça 10: escrita e
# redirecionamento fora dela, e o retrato que depois-da-acao.sh confere),
# higiene de commit, regras de
# git/gh, revisão de PR, gabaritos de commit e de PR (peça 14) e
# checagem de preview.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input
# Trava que so a pessoa resolve, aqui, deixa a marca de bloqueio sem
# resposta (block(), lib/common.sh -- decisions/0074).
MARCA_BLOQUEIO=sim

COMMAND=$(entrada comando)

# Bloqueia pela condição de gabarito que falta (peça 14,
# gabarito_pendencia em lib/convencao.sh). $1: momento (commit, pr);
# $2: nome do momento na mensagem; $3: a pendência.
bloquear_gabarito() {
  local momento="$1" nome="$2" tipo dado
  read -r tipo dado <<< "$3"
  case "$tipo" in
    ausente) block "gabarito de $nome" "o gabarito de $nome declarado pelo projeto não existe ($dado). Se isso for engano, use AUTORIZO-TRAVA: <motivo>." ;;
    sem-leitura) block_resolvivel "gabarito de $nome" "leia por inteiro o gabarito de $nome do projeto ($dado) antes -- o texto segue esse modelo. Se isso for engano, use AUTORIZO-TRAVA: <motivo>." ;;
    sem-secao) block_resolvivel "gabarito de $nome" "o texto não tem a seção '$dado' do gabarito de $nome do projeto ($(gabarito_caminho "$momento")). Reescreva com todas as seções do gabarito. Se isso for engano, use AUTORIZO-TRAVA: <motivo>." ;;
  esac
}

# ===================================================================
# SECAO 00 -- bloqueio sem resposta (decisions/0074): trava que so a
# pessoa resolve barrou uma acao e a pessoa ainda nao mandou mensagem.
# Nenhuma acao passa -- de nenhum tipo, da sessao principal ou de
# assistente do projeto -- ate a proxima mensagem dela
# (mensagem-da-pessoa.sh apaga a marca). Assistente do modulo segue so a
# propria lista (secao 0a): o juiz confere o fim da resposta.
# ===================================================================
(
[[ -s "$BLOQUEIO_SEM_RESPOSTA_FILE" ]] || exit 0
[[ -n "$(assistente_do_modulo_agindo)" ]] && exit 0
IFS=$'\t' read -r TRAVA_MARCA ALVO_MARCA < "$BLOQUEIO_SEM_RESPOSTA_FILE"
echo "[bloqueio sem resposta] a trava '$(trava_texto_curto "$TRAVA_MARCA")' barrou '$ALVO_MARCA', e só a pessoa resolve: nenhuma ação passa até a próxima mensagem dela. $BLOCK_REMINDER" >&2
exit 2
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 0a -- assistente do modulo so faz o que as instrucoes dele
# declaram (lista "pode:" no topo de assistentes/<nome>.md,
# decisions/0072). Roda antes dos padroes do projeto (secao 0): acao
# fora da lista recebe esta mensagem, que diz o que ele pode fazer.
# Quem age e reconhecido pelo dado assistente-nome ou por ter pedido as
# proprias instrucoes (consulta.sh instrucoes <nome>); quem nao e
# assistente do modulo nao e com esta secao. Fora da lista,
# toda acao e barrada, sem excecao -- e o motivo sai sem o lembrete de
# block(): o assistente refaz pelo que a lista permite, nao para.
# ===================================================================
(
NOME_ASSISTENTE=$(assistente_do_modulo)
# Assistente ainda nao reconhecido que pede as proprias instrucoes passa
# a ser esse assistente do modulo, nesta acao e nas proximas.
if [[ -z "$NOME_ASSISTENTE" ]] && e_assistente; then
  NOME_ASSISTENTE=$(assistente_reivindicado)
  [[ -n "$NOME_ASSISTENTE" ]] && assistente_registrar "$NOME_ASSISTENTE"
fi
[[ -z "$NOME_ASSISTENTE" ]] && exit 0
assistente_permite "$NOME_ASSISTENTE" && exit 0
MODULO_ATUAL=$(modulo_dir)
LISTA=$(assistente_pode "$NOME_ASSISTENTE")
LISTA="${LISTA//<modulo>/$MODULO_ATUAL}"
LISTA="${LISTA//$'\n'/; }"
echo "[assistente do módulo] '$NOME_ASSISTENTE' só faz o que as instruções dele declaram: $LISTA. Ler e listar valem só dentro do projeto; comando, um por vez, palavra por palavra como na lista, sem nada que componha, redirecione ou expanda no shell (<valor> = uma palavra que não começa com '-'). Esta ação não está na lista: refaça com uma das formas dela. Sem exceção, não é autorizável." >&2
exit 2
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 0p -- regras protegidas e conferencias do git (decisions/0075):
# a IA nunca escreve nem cita no terminal um caminho protegido
# (caminhos_protegidos, lib/common.sh: a pasta do modulo, o arquivo de
# declaracao, a configuracao e os vigias do git, e os declarados pelo
# projeto -- peca 16), nem pula ou desliga as conferencias do git. So a
# pessoa decide. Ler pela acao de leitura continua valendo. Assistente do
# modulo segue so a propria lista (secao 0a).
# ===================================================================
(
[[ -n "$(assistente_do_modulo_agindo)" ]] && exit 0
CAMINHOS_PROTEGIDOS_CACHE=$(caminhos_protegidos)
PASTA_P=$(normalize_path "$(entrada pasta-atual)")
[[ -z "$PASTA_P" ]] && PASTA_P=$(normalize_path "$HOST_PROJECT_DIR")
MOTIVO_PROTEGIDO="é regra ou ferramenta protegida (a pasta do módulo de conformidade, o arquivo de regras do projeto, a configuração e os vigias do git, ou um caminho que o projeto declarou protegido): a IA nunca escreve nem mexe aqui -- só a pessoa decide. Ler pela ação de leitura continua valendo. Se isso for engano, a pessoa usa AUTORIZO-TRAVA: <motivo>."
case "$ACAO" in
  escrever|editar)
    ALVO_P=$(caminho_absoluto "$(entrada arquivo)" "$PASTA_P")
    caminho_protegido "$ALVO_P" && block "regra protegida" "'$ALVO_P' $MOTIVO_PROTEGIDO"
    ;;
  terminal)
    SCRIPTS_MODULO=$(scripts_dos_assistentes)
    while IFS= read -r -d '' PEDACO; do
      pedaco_analisar "$PEDACO"
      MOTIVO_GIT=$(git_conferencia_desligada "$PEDACO" "$PASTA_P")
      [[ -n "$MOTIVO_GIT" ]] && block "conferência do git desligada" "'$MOTIVO_GIT' pula ou desliga as conferências do git, ou mexe na ligação do módulo -- só a pessoa decide. Se isso for engano, a pessoa usa AUTORIZO-TRAVA: <motivo>."
      pedaco_sem_palavras_reservadas
      # Script de consulta do modulo como programa: so le (decisions/0068).
      E_CONSULTA=false
      if [[ ${#PEDACO_PALAVRAS[@]} -gt 0 ]]; then
        while IFS= read -r SCRIPT_M; do
          e_script_do_modulo "${PEDACO_PALAVRAS[0]}" "$PASTA_P" "$SCRIPT_M" && { E_CONSULTA=true; break; }
        done <<< "$SCRIPTS_MODULO"
      fi
      $E_CONSULTA && continue
      for PALAVRA_P in "${PEDACO_PALAVRAS[@]}" "${PEDACO_REDIR_ARQUIVOS[@]}"; do
        [[ -z "$PALAVRA_P" ]] && continue
        ALVO_P=$(caminho_absoluto "$PALAVRA_P" "$PASTA_P")
        caminho_protegido "$ALVO_P" && block "regra protegida" "o comando cita '$ALVO_P', que $MOTIVO_PROTEGIDO"
      done
      CITADO_P=$(texto_cita_protegido "$PEDACO")
      [[ -n "$CITADO_P" ]] && block "regra protegida" "o comando cita '$CITADO_P', que $MOTIVO_PROTEGIDO"
    done < <(comando_pedacos "$COMMAND")
    ;;
esac
exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 0t -- comandos permitidos no terminal (peca 15, decisions/0074):
# declarado o bloco, cada pedaco de cada comando (comando_pedacos,
# lib/common.sh; palavras reservadas do shell nao sao programa) precisa
# bater com uma forma "permitido:", e nenhum escreve arquivo do projeto
# por redirecionamento -- escrever arquivo do projeto e acao de edicao,
# com as travas dela. Sem o bloco, nada muda. Assistente do
# modulo segue so a propria lista (secao 0a).
# ===================================================================
(
[[ "$ACAO" == "terminal" ]] || exit 0
FORMAS_TERMINAL=$(terminal_permitido_formas)
[[ -z "$FORMAS_TERMINAL" ]] && exit 0
[[ -n "$(assistente_do_modulo_agindo)" ]] && exit 0
PASTA_TERMINAL=$(normalize_path "$(entrada pasta-atual)")
LISTA_TERMINAL="${FORMAS_TERMINAL//$'\n'/; }"
while IFS= read -r -d '' PEDACO; do
  pedaco_analisar "$PEDACO"
  pedaco_sem_palavras_reservadas
  PEDACO_CURTO=$(printf '%s' "$PEDACO" | tr '\n\t' '  ' | sed -E 's/^[[:space:]]+//' | cut -c1-120)
  if [[ -n "$PEDACO_REDIR_ARQUIVO" ]] && dentro_do_projeto "$(caminho_absoluto "$PEDACO_REDIR_ARQUIVO" "$PASTA_TERMINAL")"; then
    block_resolvivel "terminal: escrita por redirecionamento" "'$PEDACO_CURTO' escreve em '$PEDACO_REDIR_ARQUIVO' por redirecionamento -- escrever arquivo é ação de edição, com as travas dela. Use a ação de escrever ou de editar arquivo. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  [[ ${#PEDACO_PALAVRAS[@]} -eq 0 ]] && continue
  PERMITIDO_TERMINAL=false
  while IFS= read -r FORMA_T; do
    [[ -z "$FORMA_T" ]] && continue
    forma_bate "$FORMA_T" "$PASTA_TERMINAL" "${PEDACO_PALAVRAS[@]}" && { PERMITIDO_TERMINAL=true; break; }
  done <<< "$FORMAS_TERMINAL"
  $PERMITIDO_TERMINAL || block_resolvivel "terminal: fora da lista permitida" "'$PEDACO_CURTO' não está entre os comandos de terminal que o projeto permite ($LISTA_TERMINAL; <valor> = uma palavra que não começa com '-', <resto> = qualquer coisa até o fim). Faça com um comando da lista; se precisar deste, a pessoa decide: AUTORIZO-TRAVA: <motivo>."
done < <(comando_pedacos "$COMMAND")
exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 0 -- padroes declarados sobre a acao (peca 5): o nome da acao
# (superficie=acao) e o comando de terminal (superficie=comando, pra
# toda acao que traga o dado "comando"). Qual acao ou comando e
# proibido, ou so pede confirmacao (acao=perguntar), e sempre
# declaracao do projeto hospedeiro. Todo padrao e conferido: uma
# confirmacao pendente nunca pula um padrao que bloqueia; ela so sai no
# fim, se nada bloquear. Roda antes de tudo, pra toda acao.
# ===================================================================
SAIDA_PADROES=$(
# Pasta onde o comando roda -- usada por valor=@git-status-limpo (ex.:
# exigir pasta limpa ao abrir PR, decisions/0063).
CONVENCAO_CWD=$(normalize_path "$(entrada pasta-atual)")
export CONVENCAO_CWD

PERGUNTA_PENDENTE=""
conferir_padroes() {
  local superficie="$1" texto="$2" padrao_id linha motivo
  [[ -z "$texto" ]] && return 0
  while IFS= read -r padrao_id; do
    [[ -z "$padrao_id" ]] && continue
    padrao_checar "$padrao_id" "$texto" && continue
    linha=$(padrao_linha_por_id "$padrao_id")
    motivo=$(padrao_campo "$linha" "motivo")
    [[ -z "$motivo" ]] && motivo="esta ação bate com o padrão '$padrao_id', declarado no arquivo de instruções do projeto."
    if [[ "$(padrao_campo "$linha" "acao")" == "perguntar" ]]; then
      trava_liberada "padrão '$padrao_id'" && continue
      [[ -z "$PERGUNTA_PENDENTE" ]] && { PERGUNTA_PENDENTE="$motivo"; PERGUNTA_ROTULO="padrão '$padrao_id'"; }
      continue
    fi
    padrao_aplicar "$padrao_id" "$texto" && continue
    if padrao_absoluto "$padrao_id"; then
      bloquear nao "$(quem_resolve_padrao "$padrao_id")" "padrão '$padrao_id'" "$motivo Sem exceção, não é autorizável."
    else
      bloquear sim "$(quem_resolve_padrao "$padrao_id")" "padrão '$padrao_id'" "$motivo Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  done < <(padrao_ids_por_superficie "$superficie")
}

conferir_padroes "acao" "$ACAO_NOME"
conferir_padroes "comando" "$COMMAND"
[[ -n "$PERGUNTA_PENDENTE" ]] && saida_perguntar "$PERGUNTA_PENDENTE" "$PERGUNTA_ROTULO"

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 1 -- leitura manual obrigatoria (peca 1). Roda pra TODA acao.
# ===================================================================
(
TRANSCRIPT=$(entrada registro-da-conversa)


if [[ "$ACAO" == "livre" ]]; then
  exit 0
fi

# Assistente (chamado pela IA principal, ou verificador de julgamento) so lendo: leitura
# obrigatoria, leitura parcial e a pergunta de fluxo=sim sao regra de
# quem trabalha na sessao principal, nunca de quem so confere uma parte
# -- ler nao muda nada (decisions/0067). Tudo que muda arquivo, e todo
# comando, continua passando pelas mesmas travas.
if e_assistente && [[ "$ACAO" =~ ^(ler|buscar|listar)$ ]]; then
  exit 0
fi
# Assistente do modulo so chega aqui com acao da lista "pode:" dele
# (secao 0a) -- toda ela so le, entao as travas de leitura nao valem
# (decisions/0072).
[[ -n "$(assistente_do_modulo)" ]] && exit 0
# Os scripts que os assistentes do modulo rodam (scripts_dos_assistentes,
# tirados das listas "pode:") so leem a declaracao, o git e o disco
# (decisions/0068, 0072). Pra qualquer outro assistente, passa so
# quando todo pedaco do comando e um deles, desta pasta do modulo.
if e_assistente && [[ "$ACAO" == "terminal" ]]; then
  SO_CADEIA=true
  PASTA_CMD=$(normalize_path "$(entrada pasta-atual)")
  SCRIPTS_MODULO=$(scripts_dos_assistentes)
  while IFS= read -r SEG; do
    PRIMEIRA=$(segmento_palavras "$SEG" | head -n 1)
    E_DO_MODULO=false
    while IFS= read -r SCRIPT; do
      e_script_do_modulo "$PRIMEIRA" "$PASTA_CMD" "$SCRIPT" && { E_DO_MODULO=true; break; }
    done <<< "$SCRIPTS_MODULO"
    $E_DO_MODULO || SO_CADEIA=false
  done < <(comando_segmentos "$COMMAND")
  $SO_CADEIA && exit 0
fi

# Ferramenta interna do projeto (bloco do .gitignore): a ação que só
# toca nela não depende da leitura obrigatória -- pelo lugar de cada
# caminho, a partir da raiz da pasta de trabalho (is_internal_tooling_path,
# command_touches_internal_tooling).
if [[ "$ACAO" == "terminal" ]]; then
  command_touches_internal_tooling "$COMMAND" && exit 0
else
  for ALVO_INTERNO in "$(entrada arquivo)" "$(entrada busca-pasta)"; do
    [[ -n "$ALVO_INTERNO" ]] && is_internal_tooling_path "$ALVO_INTERNO" && exit 0
  done
  if [[ "$ACAO" == "listar" && -n "$(entrada busca-padrao)" ]]; then
    BASE_INTERNA=$(caminho_absoluto "$(entrada busca-pasta)" "$(normalize_path "$(entrada pasta-atual)")")
    [[ -z "$BASE_INTERNA" ]] && BASE_INTERNA=$(normalize_path "$(entrada pasta-atual)")
    is_internal_tooling_path "$(entrada busca-padrao)" "$BASE_INTERNA" && exit 0
  fi
fi

if [[ "$ACAO" == "terminal" ]]; then
  echo "$(date -u +%FT%TZ) ${COMMAND}" >> "$BASH_COMMAND_LOG"
  if echo "$COMMAND" | grep -Eq '\b(git|gh)\b'; then
    exit 0
  fi
fi


UNREAD_DOC=$(first_unread_mandatory_doc)

if [[ "$ACAO" == "ler" ]]; then
  REQUESTED_FILE=$(normalize_path "$(entrada arquivo)")

  DECLARACAO_PATH=$(normalize_path "$(instructions_file_path)")
  TRANSCRIPT_PATH=$(normalize_path "$TRANSCRIPT")
  if { [[ -n "$TRANSCRIPT_PATH" ]] && paths_equal "$REQUESTED_FILE" "$TRANSCRIPT_PATH"; } || \
     { [[ -n "$DECLARACAO_PATH" ]] && paths_equal "$REQUESTED_FILE" "$DECLARACAO_PATH"; }; then
    exit 0
  fi

  if [[ -n "$UNREAD_DOC" ]]; then
    REQUESTED_BASENAME="${REQUESTED_FILE##*/}"
    IS_MANDATORY_DOC=false
    while IFS= read -r doc; do
      { paths_equal "$REQUESTED_FILE" "$doc" || paths_equal "$REQUESTED_FILE" "$(na_arvore_atual "$doc")"; } && { IS_MANDATORY_DOC=true; break; }
    done < <(mandatory_reading_doc_paths)
    if ! $IS_MANDATORY_DOC; then
      block_resolvivel "Bloqueado: leitura manual obrigatória ainda não feita ('$UNREAD_DOC') -- enquanto sobrar documento da lista, só é permitido ler esses documentos, nunca em outro arquivo primeiro (o arquivo de instruções do projeto exige a leitura deles antes de qualquer outra coisa, sem exceção). Leia '$UNREAD_DOC' antes de ler '$REQUESTED_BASENAME'. LEMBRETE PRA QUEM ESTÁ CONDUZINDO A IA: isso trava de verdade, sem negociação -- a IA deve te contar isso, em poucas palavras, e nunca tentar destravar sozinha. Só você decide se é engano (com AUTORIZO-TRAVA: <motivo>, digitado por você, nunca pela IA)."
    fi
  fi

  OFFSET_PARCIAL=$(entrada leitura-inicio)
  LIMIT_PARCIAL=$(entrada leitura-limite)
  if [[ -n "$OFFSET_PARCIAL" || -n "$LIMIT_PARCIAL" ]]; then
    if ! leitura_valida "$REQUESTED_FILE"; then
      block_resolvivel "leitura parcial sem leitura completa" "leitura parcial de '$REQUESTED_FILE' sem leitura completa válida dele nesta sessão (uma leitura vale até a conversa ser resumida). Leia o arquivo inteiro primeiro. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi

  # Artefato com fluxo=sim (peca 2): a pergunta "precisa escrever aqui?"
  # sai depois da leitura (depois-da-acao.sh), sem barrar a leitura --
  # editar exige ter lido (decisions/0073).

  exit 0
fi

if [[ -n "$UNREAD_DOC" ]]; then
  block_resolvivel "Bloqueado: leitura manual obrigatória ainda não feita ('$UNREAD_DOC') -- o arquivo de instruções do projeto exige isso antes de qualquer outra coisa, não só antes de código. Leia os documentos da lista, por inteiro, antes de usar '$ACAO_NOME'. LEMBRETE PRA QUEM ESTÁ CONDUZINDO A IA: isso trava de verdade, sem negociação -- a IA deve te contar isso, em poucas palavras, e nunca tentar destravar sozinha. Só você decide se é engano (com AUTORIZO-TRAVA: <motivo>, digitado por você, nunca pela IA)."
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 2 -- seguranca de edicao (pecas 2-7), so escrita e edicao.
# ===================================================================
if [[ "$ACAO" == "escrever" || "$ACAO" == "editar" ]]; then
(
FILE_PATH=$(normalize_path "$(entrada arquivo)")
CWD=$(normalize_path "$(entrada pasta-atual)")
TRANSCRIPT=$(entrada registro-da-conversa)

# Caminho relativo à raiz da pasta de trabalho onde o arquivo fica -- o
# que os modelos da declaração usam --, qualquer que seja a pasta atual
# da sessão (uma subpasta, por exemplo).
REL_PATH=$(caminho_relativo_a_pasta_de_trabalho "$(caminho_absoluto "$FILE_PATH" "${CWD:-$HOST_PROJECT_DIR}")")
ARTEFATO_ID=""
ARTEFATO_ESCOPO=""
if [[ -n "$FILE_PATH" ]]; then
  ARTEFATO_MATCH=$(artefato_casar_caminho "$REL_PATH")
  [[ -n "$ARTEFATO_MATCH" ]] && read -r ARTEFATO_ID ARTEFATO_ESCOPO <<< "$ARTEFATO_MATCH"
fi

NEW_CONTENT=""
if [[ "$ACAO" == "escrever" ]]; then
  NEW_CONTENT=$(entrada conteudo-novo)
elif [[ "$ACAO" == "editar" ]]; then
  NEW_CONTENT=$(entrada trecho-novo)
fi
NEW_FRAGMENT="$NEW_CONTENT"

# A pasta de estado do modulo (bloco "chamada", estado:) so e escrita
# pelo proprio modulo -- nunca por uma escrita ou edicao da IA, com ou
# sem autorizacao.
if [[ -n "$FILE_PATH" ]] && [[ "$(path_key "$FILE_PATH")/" == "$(path_key "$STATE_DIR")/"* ]]; then
  block_absoluto "pasta de estado" "$FILE_PATH fica na pasta de estado do módulo de conformidade, que só o módulo escreve. Sem exceção, não é autorizável."
fi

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
        bloquear nao "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-este texto viola o padrão '$PADRAO_ID' (tipo=$PADRAO_TIPO), declarado no arquivo de instruções.} Sem exceção, não é autorizável."
      else
        bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-este texto viola o padrão '$PADRAO_ID' (tipo=$PADRAO_TIPO), declarado no arquivo de instruções.} Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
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
      block_absoluto_resolvivel "esquema puro" "este texto tem um bloco de esquema embutido (cercado por \`\`\`yaml ou \`\`\`json) que viola o padrão '$PADRAO_ID' -- esquema de dado carrega só dado puro, mesmo embutido num documento. Sem exceção, não é autorizável."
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
      block_absoluto_resolvivel "ponteiro só aponta" "'$ARTEFATO_ID' só deve apontar (link + frase curta), nunca descrever o que outro documento já diz -- encontrei uma linha de lista longa sem link markdown. Sem exceção, não é autorizável."
    elif ! trava_liberada "ponteiro só aponta"; then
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


# 1) Reler antes de editar/sobrescrever.
if [[ -n "$FILE_PATH" ]] && { [[ "$ACAO" == "editar" ]] || { [[ "$ACAO" == "escrever" ]] && [[ -f "$FILE_PATH" ]]; }; }; then
  if ! leitura_valida "$FILE_PATH"; then
    block_resolvivel "releitura" "editando $FILE_PATH sem leitura completa válida dele nesta sessão (uma leitura vale até a conversa ser resumida). Leia antes de editar/sobrescrever. Se já leu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 2) Escrever fora da pasta de tarefa (peça 10, worktree: obrigatoria):
# vale onde o arquivo fica, nunca só a pasta onde a sessão está
# (fora_da_pasta_de_tarefa, lib/convencao.sh) -- arquivo do projeto só
# dentro da pasta de tarefa da sessão; arquivo fora do projeto (ex.:
# /tmp) não é desta trava. Pasta de estado e caminho protegido têm as
# travas deles. Sem declaração, não aciona.
ALVO_TAREFA=$(caminho_absoluto "$FILE_PATH" "${CWD:-$HOST_PROJECT_DIR}")
if fora_da_pasta_de_tarefa "$ALVO_TAREFA" && ! is_internal_tooling_path "$FILE_PATH"; then
  block_resolvivel "$TRAVA_PASTA_DE_TAREFA" "'$ALVO_TAREFA' é arquivo do projeto $(pasta_de_tarefa_motivo). $(pasta_de_tarefa_como_escrever). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

# 3) Leitura manual obrigatória antes de qualquer código.
if ! is_internal_tooling_path "$FILE_PATH"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block_resolvivel "leitura obrigatória" "leitura manual obrigatória ainda não feita ou desatualizada ('$UNREAD_DOC') -- nenhum código antes disso. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 4) Citacao exige leitura (peca 5, tipo=citacao-exige-leitura,
# superficie=edicao): toda referencia no texto novo que bate com valor=
# (regex declarada pelo projeto) precisa ter sido lida por inteiro, de
# forma valida, nesta sessao (decisions/0068). Procura a leitura pelo caminho resolvido
# (pasta do arquivo editado, pasta de trabalho, caminho como escrito) e,
# por fim, por arquivo lido com o mesmo nome -- ou cujo nome inteiro
# termina com o citado e aparece escrito no texto (a expressao pode
# cortar o nome num espaco ou numa letra acentuada). Heuristica --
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
        leitura_valida "$CANDIDATO" && { FRESCO=true; break; }
      done
      if ! $FRESCO; then
        leitura_valida_do_nome_citado "$CITADO_BASE" "$NEW_FRAGMENT" && FRESCO=true
      fi
      if ! $FRESCO; then
        PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
        block_resolvivel "citação sem leitura" "${PADRAO_MOTIVO:-este texto cita '$CITADO', sem leitura completa válida dele nesta sessão (uma leitura vale até a conversa ser resumida) (padrão '$PADRAO_ID', declarado no arquivo de instruções).} Releia '$CITADO' antes, ou, se a citação não depende do conteúdo dele, use AUTORIZO-TRAVA: <motivo>."
      fi
    done < <(echo "$NEW_FRAGMENT" | grep -oE -- "$REGEX_CITACAO" | sort -u)
  done < <(padrao_ids_por_superficie "edicao")
fi

# 4/5) Dependencia entre artefatos (peca 2, depende-de=).
if [[ -n "$FILE_PATH" ]]; then
  PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$REL_PATH")
  if [[ -n "$PAI_NAO_FRESCO" ]]; then
    read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
    block_resolvivel "ordem de escrita" "editando $FILE_PATH, que depende de '$PAI_ID' ($PAI_CAMINHO, declarado via depende-de= no arquivo de instruções), sem leitura completa válida dele nesta sessão (uma leitura vale até a conversa ser resumida). Leia $PAI_CAMINHO antes, ou use AUTORIZO-TRAVA: <motivo>."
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
    block_resolvivel "ordem de escrita" "editando $FILE_PATH, que depende de '$PAI_ESCRITA_ID' ($PAI_ESCRITA_CAMINHO, declarado via depende-de-escrita= no arquivo de instruções) ter sido ESCRITO nesta sessão -- só leitura não basta aqui. Escreva $PAI_ESCRITA_CAMINHO antes, ou, se nada precisava mudar nele desta vez, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# 6) Ultimo-do-escopo (peca 4).
if [[ -n "$FILE_PATH" ]]; then
  ULTIMO_VIOLADO=$(artefato_ultimo_do_escopo_violado "$REL_PATH")
  if [[ -n "$ULTIMO_VIOLADO" ]]; then
    block_resolvivel "ordem de escrita" "'$ULTIMO_VIOLADO' já foi tocado nesta sessão, no mesmo escopo de $FILE_PATH -- '$ULTIMO_VIOLADO' é marcado como o último artefato do escopo (ultimo-do-escopo=sim), deveria ser sempre a última coisa tocada. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  if [[ -n "$ARTEFATO_ID" ]] && artefato_ultimo_do_escopo "$ARTEFATO_ID" && [[ -f "$FILE_PATH" ]]; then
    if ! leitura_valida "$FILE_PATH"; then
      block_resolvivel "releitura" "escrevendo $FILE_PATH ('$ARTEFATO_ID', último do escopo) sem leitura completa válida dele nesta sessão (uma leitura vale até a conversa ser resumida) -- confirme o estado atual antes de sobrescrever. Releia $FILE_PATH antes, ou use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
fi

# 7/8) Sincronia de estado (peca 6).
if [[ -n "$FILE_PATH" ]]; then
  OLD_TEXT_SYNC=""
  if [[ "$ACAO" == "escrever" ]]; then
    [[ -f "$FILE_PATH" ]] && OLD_TEXT_SYNC=$(cat "$FILE_PATH" 2>/dev/null)
  elif [[ "$ACAO" == "editar" ]]; then
    # O estado é do arquivo inteiro: o de agora e o que fica depois de
    # trocar o trecho (toda ocorrência dele). Sem o arquivo, ou sem o
    # trecho nele, só os dois trechos.
    TRECHO_ANTIGO_SYNC=$(entrada trecho-antigo)
    OLD_TEXT_SYNC="$TRECHO_ANTIGO_SYNC"; NEW_TEXT_SYNC="$NEW_CONTENT"
    if [[ -f "$FILE_PATH" && -n "$TRECHO_ANTIGO_SYNC" ]]; then
      ATUAL_SYNC=$(cat "$FILE_PATH" 2>/dev/null)
      if [[ "$ATUAL_SYNC" == *"$TRECHO_ANTIGO_SYNC"* ]]; then
        OLD_TEXT_SYNC="$ATUAL_SYNC"
        NEW_TEXT_SYNC="${ATUAL_SYNC//"$TRECHO_ANTIGO_SYNC"/"$NEW_CONTENT"}"
      fi
    fi
  fi
  SINCRONIA_PENDENTE=$(sincronia_pendentes_para_arquivo "$REL_PATH" "$OLD_TEXT_SYNC" "${NEW_TEXT_SYNC-$NEW_CONTENT}" | head -n 1)
  if [[ -n "$SINCRONIA_PENDENTE" ]]; then
    block_resolvivel "sincronia" "esta edição muda o estado de $FILE_PATH, mas '$SINCRONIA_PENDENTE' ainda não foi tocado nesta sessão -- precisa acompanhar junto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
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
        bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-$FILE_PATH nunca foi versionado e este texto viola o padrão '$PADRAO_ID', declarado no arquivo de instruções.} Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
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
# de verdade, feito pelo julgamento de edicao que o projeto liga na
# propria ferramenta de IA (decisions/0060), nunca por script. Nada a
# checar aqui.

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC
fi

# ===================================================================
# SECAO 2t -- pasta de tarefa no terminal (peça 10, worktree:
# obrigatoria): nenhum pedaço do comando escreve, por redirecionamento,
# arquivo do projeto fora da pasta de tarefa da sessão -- cada destino,
# resolvido pela pasta atual (fora_da_pasta_de_tarefa,
# lib/convencao.sh). Escrever arquivo é ação de edição, dentro da pasta
# de tarefa. O que o comando escrever de outro jeito é conferido pelo
# efeito (efeito_preparar, no fim deste gancho, e efeito_conferir).
# Assistente do módulo segue só a própria lista (seção 0a).
# ===================================================================
(
[[ "$ACAO" == "terminal" ]] || exit 0
# Primeiro os destinos (só leitura do texto do comando): sem nenhum, nada
# a consultar.
DESTINOS_T=()
while IFS= read -r -d '' PEDACO; do
  pedaco_analisar "$PEDACO"
  DESTINOS_T+=("${PEDACO_REDIR_ARQUIVOS[@]}")
done < <(comando_pedacos "$COMMAND")
[[ ${#DESTINOS_T[@]} -eq 0 ]] && exit 0
[[ -n "$(worktree_obrigatoria_glob)" ]] || exit 0
[[ -n "$(assistente_do_modulo_agindo)" ]] && exit 0
PASTA_T=$(normalize_path "$(entrada pasta-atual)")
[[ -z "$PASTA_T" ]] && PASTA_T=$(normalize_path "$HOST_PROJECT_DIR")
PASTAS_DE_TRABALHO_CACHE=$(pastas_de_trabalho_do_projeto)
for DESTINO_T in "${DESTINOS_T[@]}"; do
  ALVO_T=$(caminho_absoluto "$DESTINO_T" "$PASTA_T")
  if fora_da_pasta_de_tarefa "$ALVO_T" && ! is_internal_tooling_path "$ALVO_T"; then
    block_resolvivel "$TRAVA_PASTA_DE_TAREFA" "o comando escreve em '$ALVO_T' por redirecionamento, arquivo do projeto $(pasta_de_tarefa_motivo); escrever arquivo é ação de edição, com as travas dela. $(pasta_de_tarefa_como_escrever), pela ação de escrever ou de editar arquivo. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
done
exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# ===================================================================
# SECAO 3 e 4 -- higiene de commit (peca 5/2/4/6/7, so "git commit") e
# checagem de preview (peca 2, extensao comando=) -- ambas so terminal,
# cada uma com auto-portao proprio (so agem se a condicao bater).
# ===================================================================
if [[ "$ACAO" == "terminal" ]]; then
(
CWD=$(entrada pasta-atual)
TRANSCRIPT=$(entrada registro-da-conversa)

if ! echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+commit\b'; then
  exit 0
fi

while IFS= read -r PADRAO_ID; do
  [[ -z "$PADRAO_ID" ]] && continue
  if ! padrao_aplicar "$PADRAO_ID" "$COMMAND"; then
    if padrao_absoluto "$PADRAO_ID"; then
      bloquear nao "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "a mensagem de commit viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Sem exceção, não é autorizável."
    else
      bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "a mensagem de commit viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
    fi
  fi
done < <(padrao_ids_por_superficie "commit-mensagem")

# Conteúdo preparado pro commit (commit_conteudo_violacoes, lib/convencao.sh
# -- o mesmo que o vigia do git pre-commit confere em todo commit, decisions/0089).
# Aqui, antes do comando, com as travas da sessão; cada tipo no seu ponto.
mapfile -t -d '' STAGED_FILES < <(git -C "$CWD" diff --cached --name-only -z 2>/dev/null)
VIOLACOES_COMMIT=$(commit_conteudo_violacoes "$CWD")
while IFS=$'\t' read -r TIPO_V PADRAO_ID f; do
  case "$TIPO_V" in
    padrao)
      if padrao_absoluto "$PADRAO_ID"; then
        bloquear nao "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "$f viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Sem exceção, não é autorizável."
      else
        bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "$f viola o padrão '$PADRAO_ID', declarado no arquivo de instruções. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
      fi ;;
    esquema)
      block_absoluto_resolvivel "esquema puro" "$f tem um bloco de esquema embutido (cercado por \`\`\`yaml ou \`\`\`json) que viola o padrão '$PADRAO_ID'. Esquema de dado carrega só dado puro, mesmo embutido num documento. Sem exceção, não é autorizável." ;;
  esac
done < <(printf '%s\n' "$VIOLACOES_COMMIT" | grep -E '^(padrao|esquema)'$'\t')


# Gabarito de commit declarado pelo projeto (peça 14, decisions/0070):
# lido por inteiro nesta sessão antes do commit; com secao=, cada seção
# presente na mensagem (o texto do comando).
PEND_GABARITO=$(gabarito_pendencia "commit" "$COMMAND")
[[ -n "$PEND_GABARITO" ]] && bloquear_gabarito "commit" "commit" "$PEND_GABARITO"

if ! is_internal_tooling_path "$CWD"; then
  UNREAD_DOC=$(first_unread_mandatory_doc)
  if [[ -n "$UNREAD_DOC" ]]; then
    block_resolvivel "leitura obrigatória" "não encontrei rastro de leitura completa de '$UNREAD_DOC' nesta sessão. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

for f in "${STAGED_FILES[@]}"; do
  PAI_NAO_FRESCO=$(artefato_pai_nao_fresco "$f")
  if [[ -n "$PAI_NAO_FRESCO" ]]; then
    read -r PAI_ID PAI_CAMINHO <<< "$PAI_NAO_FRESCO"
    block_resolvivel "ordem de escrita" "$f depende de '$PAI_ID' ($PAI_CAMINHO, declarado via depende-de= no arquivo de instruções), sem leitura completa válida dele nesta sessão (uma leitura vale até a conversa ser resumida). Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  PAI_NAO_ESCRITO=$(artefato_pai_nao_escrito "$f")
  if [[ -n "$PAI_NAO_ESCRITO" ]]; then
    read -r PAI_ESCRITA_ID PAI_ESCRITA_CAMINHO <<< "$PAI_NAO_ESCRITO"
    block_resolvivel "ordem de escrita" "$f depende de '$PAI_ESCRITA_ID' ($PAI_ESCRITA_CAMINHO, declarado via depende-de-escrita= no arquivo de instruções) ter sido escrito nesta sessão -- só leitura não basta aqui. Se nada precisava mudar nele, use AUTORIZO-TRAVA: <motivo>."
  fi
done

# Padrao declarado so pra arquivo novo neste commit (peca 5,
# superficie=commit-diff-novo).
while IFS=$'\t' read -r _ PADRAO_ID f; do
  [[ -z "$PADRAO_ID" ]] && continue
  PADRAO_MOTIVO=$(padrao_campo "$(padrao_linha_por_id "$PADRAO_ID")" "motivo")
  bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-$f é arquivo novo e viola o padrão '$PADRAO_ID', declarado no arquivo de instruções.} Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
done < <(printf '%s\n' "$VIOLACOES_COMMIT" | grep '^novo'$'\t')

if [[ -f "$EDIT_LOG" ]]; then
  VIOLACAO_ULTIMO=$(artefato_ultimo_violacoes_em_log "$EDIT_LOG" | head -n 1)
  if [[ -n "$VIOLACAO_ULTIMO" ]]; then
    read -r ID_ULTIMO ID_ENTRADA CAMINHO_ENTRADA <<< "$VIOLACAO_ULTIMO"
    block_resolvivel "último do escopo" "'$ID_ULTIMO' já tinha sido tocado nesta sessão quando '$ID_ENTRADA' ($CAMINHO_ENTRADA) foi editado depois, no mesmo escopo -- '$ID_ULTIMO' é marcado como o último artefato do escopo (ultimo-do-escopo=sim), deveria ser sempre a última coisa tocada. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# Arquivo que, quando muda num commit, exige outro arquivo mudando
# junto (peca 5, tipo=exige-companheiro: caminho= e o arquivo vigiado;
# valor= e a lista, separada por virgula, de globs dos companheiros
# aceitos). Qual arquivo e vigiado e sempre declaracao do projeto.
while IFS=$'\t' read -r _ PADRAO_ID VIGIADO; do
  [[ -z "$PADRAO_ID" ]] && continue
  PADRAO_LINHA=$(padrao_linha_por_id "$PADRAO_ID")
  COMPANHEIROS=$(convencao_campo "$PADRAO_LINHA" "valor")
  PADRAO_MOTIVO=$(padrao_campo "$PADRAO_LINHA" "motivo")
  bloquear sim "$(quem_resolve_padrao "$PADRAO_ID")" "padrão '$PADRAO_ID'" "${PADRAO_MOTIVO:-$VIGIADO mudou neste commit sem nenhum arquivo companheiro ($COMPANHEIROS) mudando junto, como declarado no arquivo de instruções.} Se já confirmou que não precisa, use AUTORIZO-TRAVA: <motivo>."
done < <(printf '%s\n' "$VIOLACOES_COMMIT" | grep '^companheiro'$'\t')

for f in "${STAGED_FILES[@]}"; do
  OLD_SYNC=$(git -C "$CWD" show "HEAD:$f" 2>/dev/null)
  NEW_SYNC=$(git -C "$CWD" show ":$f" 2>/dev/null)
  SINCRONIA_PENDENTE=$(sincronia_pendentes_para_arquivo "$f" "$OLD_SYNC" "$NEW_SYNC" | head -n 1)
  if [[ -n "$SINCRONIA_PENDENTE" ]]; then
    block_resolvivel "sincronia" "$f muda de estado neste commit, mas '$SINCRONIA_PENDENTE' ainda não foi tocado nesta sessão -- precisa acompanhar junto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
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

VIOLACAO_PENDENCIA=$(printf '%s\n' "$VIOLACOES_COMMIT" | grep '^pendencia'$'\t' | head -n 1)
if [[ -n "$VIOLACAO_PENDENCIA" ]]; then
  IFS=$'\t' read -r _ ID_PEND CAMINHO_PEND <<< "$VIOLACAO_PENDENCIA"
  block_resolvivel "pendência resolvida sem ponteiro" "$CAMINHO_PEND marca um item como resolvido (regra '$ID_PEND', declarada no arquivo de instruções) com um resumo longo, sem link markdown, em vez de só apontar pra onde a decisão mora de verdade. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# -------------------------------------------------------------------
# SECAO 3b -- regras de git (branch protegida/de integração/estável,
# --no-ff, base do PR, etc.). Nome de branch nunca fixo -- lido de branches_protegidas_linhas/
# branch_do_papel (peça 8, lib/convencao.sh), declarado no arquivo de
# instruções do projeto hospedeiro.
# -------------------------------------------------------------------
(
CWD=$(normalize_path "$(entrada pasta-atual)")
TRANSCRIPT=$(entrada registro-da-conversa)

if ! echo "$COMMAND" | grep -Eq '\bgit\b|\bgh\b'; then
  exit 0
fi

BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null)
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")
BRANCH_ESTAVEL=$(branch_do_papel "estavel")

# Branches que o comando reescreve ou apaga (comando_reescritas,
# lib/common.sh) -- a atual ou a que o comando nomeia; "*" = qualquer uma.
REESCRITAS=$(comando_reescritas "$COMMAND" "$CWD")
IS_REWRITE=false
[[ -n "$REESCRITAS" ]] && IS_REWRITE=true
BRANCH_REESCRITA=""
while IFS= read -r B_REESCRITA; do
  [[ -z "$B_REESCRITA" ]] && continue
  if [[ "$B_REESCRITA" == "*" ]]; then
    B_REESCRITA=$(branches_protegidas_nomes | head -n 1)
    [[ -n "$B_REESCRITA" ]] && { BRANCH_REESCRITA="$B_REESCRITA"; break; }
  elif branch_e_protegida "$B_REESCRITA"; then
    BRANCH_REESCRITA="$B_REESCRITA"; break
  fi
done <<< "$REESCRITAS"

if [[ -n "$BRANCH_REESCRITA" ]]; then
  if confirmation_confirmed "$CONFIRMACAO_SOBRESCREVER_PROTEGIDA"; then
    log_override "antes-da-acao:git_rules" "reescrita de histórico em $BRANCH_REESCRITA: $(cat "${CONFIRM_DIR}/${CONFIRMACAO_SOBRESCREVER_PROTEGIDA}" 2>/dev/null)"
  else
    block_absoluto "reescrita de histórico" "o comando reescreve ou apaga a história de '$BRANCH_REESCRITA' (branch protegida, declarada no arquivo de instruções), e isso não é permitido -- AUTORIZO-TRAVA não libera isso, de propósito (risco grande demais pra confirmação genérica de rotina). Só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>."
  fi
fi

# Commit direto em branch protegida: a mesma decisão do vigia do git
# pre-commit (commit_direto_em_branch_protegida, peça 8 -- branch atual
# protegida, já com commit, sem mesclagem em andamento), aqui só quando
# o comando faz commit e não é mesclagem. Com a frase da pessoa valendo
# nesta sessão, este commit fica anotado (commit_direto_liberar): é o
# único que o vigia do git aceita, uma vez.
if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+commit\b' && ! echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  BRANCH_DIRETO=$(commit_direto_em_branch_protegida "$CWD")
  if [[ -n "$BRANCH_DIRETO" ]]; then
    if confirmation_confirmed "$CONFIRMACAO_SOBRESCREVER_PROTEGIDA"; then
      log_override "antes-da-acao:git_rules" "commit direto em $BRANCH_DIRETO: $(cat "${CONFIRM_DIR}/${CONFIRMACAO_SOBRESCREVER_PROTEGIDA}" 2>/dev/null)"
      commit_direto_liberar "$BRANCH_DIRETO" "$CWD"
    else
      block_absoluto "commit direto em branch protegida" "commit novo direto em '$BRANCH_DIRETO' (branch protegida) não é permitido -- AUTORIZO-TRAVA não libera isso, de propósito. '$BRANCH_DIRETO' só recebe conteúdo por 'git merge --no-ff', nunca por 'git commit' direto (branch protegida, declarada no arquivo de instruções). Se for mesmo necessário, só libera com a frase específica, escrita por você: AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>."
    fi
  fi
fi

if [[ -n "$BRANCH_INTEGRACAO" && "$BRANCH" == "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  if ! echo "$COMMAND" | grep -q -- '--no-ff'; then
    block_resolvivel "merge sem --no-ff" "merge em '$BRANCH_INTEGRACAO' (branch de integração) sempre usa --no-ff. Só adicionar a flag, não precisa de autorização."
  fi
fi

if [[ -n "$BRANCH_ESTAVEL" ]] && comando_tem_segmento "$ABRE_PR_INICIO" "$COMMAND"; then
  if echo "$COMMAND" | grep -Eq "\\-\\-base[[:space:]]+${BRANCH_ESTAVEL}\\b"; then
    block_resolvivel "PR com base errada" "PR nunca vai direto pra '$BRANCH_ESTAVEL' (branch estável)${BRANCH_INTEGRACAO:+, sempre pra '$BRANCH_INTEGRACAO'}."
  fi
fi

# Remocao manual de worktree: roda o que o projeto declarou pra antes
# de remover (peca 10, worktree: antes-de-remover) -- mesmo cuidado de
# remover-pasta-de-tarefa.sh.
if echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+remove\b'; then
  WT_PATH=$(echo "$COMMAND" | sed -E 's#.*worktree[[:space:]]+remove[[:space:]]+##' | awk '{print $1}')
  if [[ "$WT_PATH" == /* ]]; then FULL_WT_PATH="$WT_PATH"; else FULL_WT_PATH="${CWD}/${WT_PATH}"; fi
  worktree_rodar_antes_de_remover "$FULL_WT_PATH" >/dev/null
fi


# Investigar antes de reescrever (peca 8, reescrita-exige-investigacao:)
# -- confere no registro de comandos desta sessao, nunca na conversa.
REGEX_INVESTIGACAO=$(regra_git_campo "reescrita-exige-investigacao" "regex")
if $IS_REWRITE && [[ -n "$REGEX_INVESTIGACAO" ]]; then
  if ! grep -Eq -- "$REGEX_INVESTIGACAO" "$BASH_COMMAND_LOG" 2>/dev/null; then
    block_resolvivel "investigar antes de reescrever" "antes de reescrever histórico, confira o estado real primeiro (comando que bata com '$REGEX_INVESTIGACAO', declarado no arquivo de instruções). Se já conferiu de outro jeito, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

WT_GLOB=$(worktree_obrigatoria_glob)
if [[ -n "$WT_GLOB" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+(checkout|switch)\b' && ! convencao_caminho_bate_glob "$CWD" "$WT_GLOB"; then
  if ! echo "$COMMAND" | grep -Eq '\bcheckout\b.*--[[:space:]]'; then
    block_resolvivel "branch fora de worktree" "trocar de branch fora de uma worktree. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
fi

# Cada branch que o merge traz, sem as opções nem o valor delas
# (git_alvos_de_merge, lib/common.sh): "-m <mensagem>" não é branch.
if [[ -n "$BRANCH_INTEGRACAO" && "$BRANCH" == "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+merge\b'; then
  while IFS= read -r MERGE_TARGET; do
    [[ -z "$MERGE_TARGET" ]] && continue
    PR_COUNT=$(gh pr list --state all --head "$MERGE_TARGET" --json number 2>/dev/null | jq 'length' 2>/dev/null)
    if [[ "${PR_COUNT:-0}" -eq 0 ]]; then
      block "merge sem PR" "nenhum PR (aberto, fechado ou mesclado) encontrado com origem no branch '$MERGE_TARGET' -- o arquivo de instruções do projeto exige PR sempre antes de mesclar em '$BRANCH_INTEGRACAO', nunca merge direto. Se isso for engano (gh não autenticado, PR criado por outro caminho), use AUTORIZO-TRAVA: <motivo>."
    fi
  done < <(git_alvos_de_merge "$COMMAND" "$CWD")
fi

# Worktree a partir da ref local da branch de integração: com remoto
# (remoto_da_branch, peça 8 -- nenhum nome de remoto fixo), a base certa
# é a cópia do remoto; sem remoto, a ref local é a única cópia e nada
# barra.
if [[ -n "$BRANCH_INTEGRACAO" ]] && echo "$COMMAND" | grep -Eq '\bgit[[:space:]]+worktree[[:space:]]+add\b' && echo "$COMMAND" | grep -Eq "(^|[[:space:]])${BRANCH_INTEGRACAO}([[:space:]]|\$)"; then
  COPIA_INTEGRACAO=$(copia_remota_da_branch "$BRANCH_INTEGRACAO" "$CWD")
  if [[ -n "$COPIA_INTEGRACAO" ]] && ! echo "$COMMAND" | grep -qF -- "$COPIA_INTEGRACAO"; then
    block_resolvivel "worktree pode nascer desatualizada" "'git worktree add' com base '$BRANCH_INTEGRACAO' (ref local) pode criar uma worktree atrasada em relação ao remoto -- já aconteceu de verdade (uma worktree nasceu 11 minutos depois de uma mesclagem já aceita no remoto). Rode 'git fetch $(remoto_da_branch "$BRANCH_INTEGRACAO" "$CWD") $BRANCH_INTEGRACAO' e use '$COPIA_INTEGRACAO' como base em vez de '$BRANCH_INTEGRACAO'. Se isso for engano (ref local já confirmada fresca agora mesmo), use AUTORIZO-TRAVA: <motivo>."
  fi
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

# -------------------------------------------------------------------
# SECAO 3c -- revisao e descricao de PR -- so "gh pr create".
# -------------------------------------------------------------------
(
if ! comando_tem_segmento "$ABRE_PR_INICIO" "$COMMAND"; then
  exit 0
fi


# Revisão de PR da própria tarefa: a registrada (consulta.sh
# registrar-revisao) na branch da pasta onde o PR é aberto, depois da
# última edição desta sessão -- a de outra tarefa, ou de outra pasta, não
# vale.
BRANCH_PR=$(git -C "$(normalize_path "$(entrada pasta-atual)")" branch --show-current 2>/dev/null)
case "$(revisao_de_pr_pendencia "$BRANCH_PR")" in
  faltando)
    block_resolvivel "revisão de PR faltando" "nenhuma revisão de PR (assistentes/revisar-pr.md, na pasta do módulo) registrada pra esta tarefa (branch '${BRANCH_PR:-?}') -- rode a revisão, da pasta de trabalho da tarefa, antes de abrir o PR. Se já revisou de outro jeito, use AUTORIZO-TRAVA: <motivo>."
    ;;
  desatualizada)
    block_resolvivel "revisão de PR desatualizada" "a última revisão de PR (assistentes/revisar-pr.md) é anterior à última edição desta tarefa -- algo mudou depois da revisão. Rode a revisão de novo, ou, se a mudança não afeta o que os revisores checam, use AUTORIZO-TRAVA: <motivo>."
    ;;
esac

# Gabarito de PR declarado pelo projeto (peça 14, decisions/0070) --
# nenhum caminho nem formato de modelo no código. Sem gabarito
# declarado, nada a conferir no corpo.
[[ -z "$(gabarito_caminho "pr")" ]] && exit 0

# --body-file le o arquivo de verdade, resolvendo caminho relativo
# contra o cwd do proprio comando (resolve_path_string, lib/common.sh)
# -- decisions/0059. Sem --body nem --body-file, nao ha corpo nenhum pra
# seguir o gabarito: bloqueia igual a corpo fora do gabarito.
CWD_PR=$(normalize_path "$(entrada pasta-atual)")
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
    block_resolvivel "corpo do PR (arquivo) não encontrado" "o comando usa --body-file apontando pra '$BODY_FILE_RAW', mas nenhum arquivo foi encontrado em '$BODY_FILE_PATH' -- sem conseguir ler o conteúdo, não dá pra confirmar se segue o gabarito de PR do projeto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
  fi
  SOURCE_TEXT=$(cat "$BODY_FILE_PATH")
elif echo "$COMMAND" | grep -Eq -- '--body\b'; then
  SOURCE_TEXT="$COMMAND"
else
  block_resolvivel "corpo do PR ausente" "o comando 'gh pr create' não usa --body nem --body-file -- sem corpo nenhum, não tem como seguir o gabarito de PR do projeto. Se isso for engano, use AUTORIZO-TRAVA: <motivo>."
fi

# Gabarito lido por inteiro nesta sessão; com secao=, cada seção
# presente no corpo.
PEND_GABARITO=$(gabarito_pendencia "pr" "$SOURCE_TEXT")
[[ -n "$PEND_GABARITO" ]] && bloquear_gabarito "pr" "PR" "$PEND_GABARITO"

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC

(
CWD=$(normalize_path "$(entrada pasta-atual)")

CMD_ID=$(artefato_casar_comando "$COMMAND")
[[ -z "$CMD_ID" ]] && exit 0


# Antes de rodar o comando declarado (peca 2, artefato comando=), cada
# escopo com arquivo alterado que cai num artefato-catalogo ("/**")
# precisa ter pelo menos um dos artefatos de depende-de= desse comando
# tocado nesta sessao, no mesmo escopo. Sem depende-de= declarado, nada
# a conferir.
CMD_PAIS=$(artefato_campo "$(artefato_linha_por_id "$CMD_ID")" "depende-de")
if [[ -n "$CMD_PAIS" ]]; then
  ESCOPOS_ALTERADOS=$(
    git -C "$CWD" status --porcelain=v1 -z --untracked-files=all --no-renames 2>/dev/null |
    while IFS= read -r -d '' caminho; do
      caminho="${caminho:3}"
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
      block_resolvivel "documentação antes do teste" "o escopo '$ESCOPO_ALT' tem arquivo alterado, mas nenhum de '$CMD_PAIS' (depende-de= do comando '$CMD_ID', declarado no arquivo de instruções) foi tocado nesta sessão nesse escopo. Se a mudança realmente não precisa disso, use AUTORIZO-TRAVA: <motivo>; senão, escreva antes de rodar."
    fi
  done
fi

exit 0
)
EC=$?; [[ $EC -ne 0 ]] && exit $EC
fi

# A ação vai rodar: os retratos do que é conferido pelo efeito (caminhos
# protegidos, referências do git, o que fica fora da pasta de tarefa) e o
# que a pessoa liberou pra ela, conferidos depois da ação e no fim da
# resposta (efeito_preparar, lib/convencao.sh -- decisions/0090). Antes de
# gastar as liberações.
efeito_preparar

# A acao passa: as liberacoes dela (AUTORIZO-TRAVA) foram usadas e se
# gastam aqui (decisions/0073).
liberacoes_gastar

# Uma decisao so, no fim, depois de tudo conferido: a pergunta de um
# padrao do projeto (secao 0), se houver; senao, a aprovacao da acao que
# esta na lista "pode:" do assistente do modulo que age (decisions/0072)
# -- no formato que o projeto declarou (saida: permitir); sem formato,
# nada sai e a ferramenta decide como sempre.
if [[ -n "$SAIDA_PADROES" ]]; then
  printf '%s\n' "$SAIDA_PADROES"
else
  NOME_ASSISTENTE=$(assistente_do_modulo)
  [[ -n "$NOME_ASSISTENTE" ]] && assistente_permite "$NOME_ASSISTENTE" && \
    saida_permitir "ação da lista pode: de '$NOME_ASSISTENTE', assistente do módulo de conformidade."
fi

exit 0
