#!/bin/bash
# lib/convencao.sh
#
# Dezesseis peças genéricas de convenção de projeto -- o módulo nunca
# conhece nome de pasta, nome de documento, quantidade ou ordem de
# artefato, frase proibida, ou exemplo de projeto algum. Toda
# declaração mora no arquivo de instruções do projeto hospedeiro
# (localizado via instructions_file_path, peça 1, logo abaixo), dentro
# de um bloco marcado por "<!-- conformidade-<nome>-inicio -->" /
# "<!-- conformidade-<nome>-fim -->" -- um bloco por peça.
#
# Depende de lib/common.sh já carregado (HOST_PROJECT_DIR,
# normalize_path, resolve_path_string, path_key, synthesis_age,
# leitura_valida, confirmation_confirmed). Todo script que usar
# qualquer função deste arquivo precisa dar source nos dois arquivos
# (lib/common.sh e lib/convencao.sh) -- a ordem entre os dois `source`
# não importa, só a presença dos dois antes da primeira chamada.
#
# Nenhuma função aqui lê o arquivo de instruções mais de uma vez por
# chamada de função -- cada uma relê do zero, sem cache entre chamadas
# dentro do mesmo gancho (ver Riscos e limites, desenho desta rodada).

# --- Peça 1 -- descoberta do arquivo de declaração -----------------
#
# Fonte única: a configuração do git do projeto, chave
# conformidade.declaracoes (escrita por scripts/instalar.sh) -- caminho
# do arquivo de declaração do projeto, relativo à raiz dele
# (HOST_PROJECT_DIR) ou absoluto. Lida do mesmo jeito pelos ganchos,
# pelos vigias do git, por scripts/cadeia.sh e por scripts/consulta.sh.
# Sem nome suposto, sem candidato fixo: sem a chave, nenhum mecanismo
# que dependa dela aciona nada. Lida uma vez por processo (o git é
# consultado só na primeira chamada; as seguintes, inclusive dentro de
# subshell, reaproveitam DECLARACOES_RELPATH).

instructions_file_relpath_cru() {
  if [[ -z "${DECLARACOES_RELPATH+x}" ]]; then
    DECLARACOES_RELPATH=""
    [[ -n "$HOST_PROJECT_DIR" ]] && DECLARACOES_RELPATH=$(git -C "$HOST_PROJECT_DIR" config --get conformidade.declaracoes 2>/dev/null | head -n 1 | tr -d '\r')
  fi
  printf '%s' "$DECLARACOES_RELPATH"
}

instructions_file_path() {
  local relpath resolvido
  relpath=$(instructions_file_relpath_cru)
  [[ -n "$relpath" ]] || return 0
  relpath=$(normalize_path "$relpath")
  if [[ "$relpath" == /* || "$relpath" =~ ^[A-Za-z]:/ ]]; then
    resolvido="$relpath"
  else
    resolvido=$(resolve_path_string "$HOST_PROJECT_DIR" "$relpath")
  fi
  [[ -n "$resolvido" && -f "$resolvido" ]] && echo "$resolvido"
}

# Mesmo caminho, como declarado (pra mensagem, pathspec de git diff,
# etc.) -- só depois de confirmar, via instructions_file_path, que o
# arquivo de verdade existe.
instructions_file_relpath() {
  [[ -n "$(instructions_file_path)" ]] || return 0
  instructions_file_relpath_cru
}

# Generaliza o bloco marcado: extrai o texto entre
# "<!-- conformidade-<nome>-inicio -->" e "<!-- conformidade-<nome>-fim -->"
# dentro do arquivo devolvido por instructions_file_path. Vazio se o
# arquivo não existir ou o bloco não existir.
instructions_section() {
  local nome="$1" arquivo inicio fim
  arquivo=$(instructions_file_path)
  [[ -n "$arquivo" ]] || return 0
  inicio="<!-- conformidade-${nome}-inicio -->"
  fim="<!-- conformidade-${nome}-fim -->"
  awk -v inicio="$inicio" -v fim="$fim" '
    $0 == inicio { dentro=1; next }
    $0 == fim { dentro=0 }
    dentro { print }
  ' "$arquivo"
}

# --- Helpers de sintaxe de declaração, comuns às sete peças ---------
#
# Toda linha de declaração ("artefato: ...", "padrao: ...",
# "portao: ...", "sincronia: ...") segue o mesmo formato de campo:
# chave=valor (sem aspas, sem espaço) OU chave="valor com espaco"
# (aspas sempre aceitas, única forma pra valor com espaço). Extrator
# único -- nunca uma cópia da mesma regex por peça.

convencao_campo() {
  local linha="$1" chave="$2"
  if [[ "$linha" =~ (^|[[:space:]])${chave}=\"([^\"]*)\" ]]; then
    echo "${BASH_REMATCH[2]}"
  elif [[ "$linha" =~ (^|[[:space:]])${chave}=([^[:space:]]+) ]]; then
    echo "${BASH_REMATCH[2]}"
  fi
}

# Token bare logo depois da tag ("artefato:"/"padrao:"/"portao:"/
# "sincronia:") -- o id (ou, pra "sincronia:", que não tem id próprio,
# o primeiro campo da linha; sincronia_destino_pendente nunca chama
# esta função por não precisar de id).
convencao_primeiro_token() {
  local linha="$1"
  echo "$linha" | awk '{print $2}'
}

# Wrappers nomeados por peça -- mesma função central acima, nunca três
# cópias da mesma regex (artefato_campo, padrao_campo, portao_campo).
artefato_campo() { convencao_campo "$1" "$2"; }
padrao_campo() { convencao_campo "$1" "$2"; }
portao_campo() { convencao_campo "$1" "$2"; }

# --- Peça 2 -- artefato com template de caminho e dependência -------
#
# Bloco: <!-- conformidade-artefatos-inicio --> / -fim -->.
#
# artefato: <id> caminho=<caminho-modelo-com-{escopo}> [depende-de=<id>[,<id>...]] [depende-de-escrita=<id>[,<id>...]] [so-ponteiro=sim [so-ponteiro-estrita=bloqueio]] [ultimo-do-escopo=sim]
# artefato: <id> comando=<regex-do-comando> [depende-de=<id>[,<id>...]]
#
# Casamento usa ordem de declaração, primeiro-que-bate-vence -- o
# projeto declara os templates mais específicos antes do(s)
# catálogo(s) com "/**". Template malformado (zero ou mais de um
# {escopo}) não é validado em tempo de leitura -- tende a não casar
# nada (falha fechada).
#
# depende-de= exige leitura válida do pai; depende-de-escrita= exige
# que o pai tenha sido de fato ESCRITO (escrita ou edição) nesta sessão, não
# só lido -- pro caso em que o fluxo do projeto hospedeiro exige que
# uma etapa seja efetivamente feita, não só revisitada. Os dois campos
# convivem, em ids diferentes da mesma declaração; nenhum substitui o
# outro.

artefatos_linhas() {
  instructions_section "artefatos" | grep -E '^artefato:'
}

# escopo-ignorado: <nome>[,<nome>...] -- linha opcional no mesmo bloco
# de artefatos. Escopo declarado aqui (ex.: uma pasta-molde) nunca casa
# com artefato nenhum -- nenhuma peça que dependa de artefato age sobre
# ele. Sem a linha, nenhum escopo é ignorado.
escopos_ignorados() {
  instructions_section "artefatos" | grep -E '^escopo-ignorado:' | sed -E 's/^escopo-ignorado:[[:space:]]*//' | tr ',' '\n' | tr -d '[:space:]\r' | grep -v '^$'
}

escopo_ignorado() {
  local escopo="$1"
  [[ -z "$escopo" ]] && return 1
  escopos_ignorados | grep -qxF -- "$escopo"
}

artefato_id() {
  convencao_primeiro_token "$1"
}

artefato_linha_por_id() {
  local id="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(artefato_id "$linha")" == "$id" ]] && { echo "$linha"; return 0; }
  done < <(artefatos_linhas)
}

# Tem campo comando= em vez de caminho= -- artefato sem escopo
# (singleton), casado contra o texto de um comando de terminal inteiro.
artefato_e_comando() {
  local linha="$1"
  [[ -n "$(convencao_campo "$linha" "comando")" ]]
}

# Regex ancorada (^...$) a partir de um template de caminho:
# {escopo} -> grupo de captura ([^/]+); "/**" final -> "/.*" (qualquer
# coisa a partir dali, inclusive barras). Todo caractere especial de
# ERE na parte literal do template é escapado antes da substituição de
# {escopo}, pra um "." literal no template (ex. "concept.md") nunca
# virar "qualquer caractere" na comparação.
artefato_regex_caminho() {
  local modelo="$1" catalogo=false corpo
  corpo="$modelo"
  if [[ "$corpo" == *'/**' ]]; then
    catalogo=true
    corpo="${corpo%/**}"
  fi
  corpo="${corpo//\{escopo\}/__ESCOPO__}"
  corpo=$(echo "$corpo" | sed -E 's/([.[\*^$+?(){}|\\])/\\\1/g')
  corpo="${corpo//__ESCOPO__/([^\/]+)}"
  if $catalogo; then
    echo "^${corpo}/.*\$"
  else
    echo "^${corpo}\$"
  fi
}

# Stdout "<id> <escopo>" do primeiro artefato tipo-caminho (nunca
# tipo-comando) cujo template bate com caminho_rel; vazio se nenhum
# bater. Primeiro-que-bate-vence, na ordem de declaração.
artefato_casar_caminho() {
  local caminho_rel="$1" linha id regex escopo
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    artefato_e_comando "$linha" && continue
    id=$(artefato_id "$linha")
    regex=$(artefato_regex_caminho "$(convencao_campo "$linha" "caminho")")
    [[ -z "$regex" ]] && continue
    if [[ "$caminho_rel" =~ $regex ]]; then
      escopo="${BASH_REMATCH[1]}"
      escopo_ignorado "$escopo" && return 0
      echo "$id $escopo"
      return 0
    fi
  done < <(artefatos_linhas)
}

# Stdout "<id>" do primeiro artefato tipo-comando cujo regex (campo
# comando=, usado cru, sem escapagem -- já é regex ERE na própria
# declaração) bate em algum lugar do texto do comando; vazio se nenhum
# bater.
artefato_casar_comando() {
  local texto_cmd="$1" linha id regex
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    artefato_e_comando "$linha" || continue
    id=$(artefato_id "$linha")
    regex=$(convencao_campo "$linha" "comando")
    [[ -z "$regex" ]] && continue
    if [[ "$texto_cmd" =~ $regex ]]; then
      echo "$id"
      return 0
    fi
  done < <(artefatos_linhas)
}

# Substitui {escopo} no template de caminho do id indicado, devolve o
# caminho relativo concreto. Só faz sentido pra artefato tipo-caminho
# (comando= não tem {escopo} nem escopo).
artefato_caminho_resolvido() {
  local id="$1" escopo="$2" linha modelo
  linha=$(artefato_linha_por_id "$id")
  [[ -z "$linha" ]] && return 0
  modelo=$(convencao_campo "$linha" "caminho")
  [[ -z "$modelo" ]] && return 0
  echo "${modelo//\{escopo\}/$escopo}"
}

# Lista (uma por linha) dos ids em depende-de= do artefato indicado.
artefato_pais() {
  local id="$1" linha valor
  linha=$(artefato_linha_por_id "$id")
  [[ -z "$linha" ]] && return 0
  valor=$(convencao_campo "$linha" "depende-de")
  [[ -z "$valor" ]] && return 0
  echo "$valor" | tr ',' '\n'
}

# Lista (uma por linha) dos ids em depende-de-escrita= do artefato
# indicado -- irmão de artefato_pais, campo separado: um projeto pode
# exigir só leitura válida de um pai (depende-de=) e exigir escrita de
# verdade de outro (depende-de-escrita=), nunca os dois no mesmo id.
artefato_pais_escrita() {
  local id="$1" linha valor
  linha=$(artefato_linha_por_id "$id")
  [[ -z "$linha" ]] && return 0
  valor=$(convencao_campo "$linha" "depende-de-escrita")
  [[ -z "$valor" ]] && return 0
  echo "$valor" | tr ',' '\n'
}

# Cadeia do fluxo de um arquivo (decisions/0068): todo artefato de que
# o artefato do arquivo depende, direta ou indiretamente (depende-de= e
# depende-de-escrita=), no mesmo escopo -- só pela declaração do
# projeto, nunca por escolha do módulo. Uma linha por documento,
# "<id> <caminho relativo à raiz>"; artefato catálogo ("/**") lista cada
# arquivo existente dentro dele; artefato de comando (sem caminho=) fica
# de fora. Uso: scripts/cadeia.sh.
artefato_cadeia() {
  local caminho_rel="$1" raiz="${2:-.}" match id escopo atual pai caminho base f
  match=$(artefato_casar_caminho "$caminho_rel")
  [[ -z "$match" ]] && return 0
  read -r id escopo <<< "$match"
  local -a fila=("$id") vistos=("$id")
  while ((${#fila[@]})); do
    atual="${fila[0]}"; fila=("${fila[@]:1}")
    while IFS= read -r pai; do
      [[ -z "$pai" ]] && continue
      [[ " ${vistos[*]} " == *" $pai "* ]] && continue
      vistos+=("$pai"); fila+=("$pai")
      caminho=$(artefato_caminho_resolvido "$pai" "$escopo")
      [[ -z "$caminho" ]] && continue
      if [[ "$caminho" == *"/**" ]]; then
        base="${caminho%/\*\*}"
        [[ -d "$raiz/$base" ]] || continue
        while IFS= read -r f; do echo "$pai $f"; done < <(cd "$raiz" && find "$base" -type f | sort)
      elif [[ -f "$raiz/$caminho" ]]; then
        echo "$pai $caminho"
      fi
    done < <({ artefato_pais "$atual"; artefato_pais_escrita "$atual"; } | sort -u)
  done
}

artefato_ultimo_do_escopo() {
  local id="$1" linha
  linha=$(artefato_linha_por_id "$id")
  [[ -z "$linha" ]] && return 1
  [[ "$(convencao_campo "$linha" "ultimo-do-escopo")" == "sim" ]]
}

# "julgamento" (default, so-ponteiro=sim sem so-ponteiro-estrita) |
# "bloqueio" (so-ponteiro-estrita=bloqueio) | "" (não é so-ponteiro).
artefato_so_ponteiro_modo() {
  local id="$1" linha so_ponteiro estrita
  linha=$(artefato_linha_por_id "$id")
  so_ponteiro=$(convencao_campo "$linha" "so-ponteiro")
  [[ "$so_ponteiro" == "sim" ]] || return 0
  estrita=$(convencao_campo "$linha" "so-ponteiro-estrita")
  if [[ "$estrita" == "bloqueio" ]]; then
    echo "bloqueio"
  else
    echo "julgamento"
  fi
}

# Gate de dependência (tempo de edição) -- casa caminho_rel; sem match
# ou sem depende-de -> vazio (passa). Pra cada pai em artefato_pais,
# resolve o caminho concreto (mesmo escopo) e testa leitura_valida
# (lib/common.sh, decisions/0068) -- chave sempre pelo
# caminho relativo COMPLETO e resolvido, nunca basename (fecha o
# vazamento de frescor entre instâncias: cada escopo tem chave
# distinta por construção). Primeiro pai não fresco: stdout
# "<id-pai> <caminho-pai-resolvido>".
artefato_pai_nao_fresco() {
  local caminho_rel="$1"
  local match id escopo pai caminho_pai
  match=$(artefato_casar_caminho "$caminho_rel")
  [[ -z "$match" ]] && return 0
  read -r id escopo <<< "$match"
  while IFS= read -r pai; do
    [[ -z "$pai" ]] && continue
    caminho_pai=$(artefato_caminho_resolvido "$pai" "$escopo")
    [[ -z "$caminho_pai" ]] && continue
    if ! leitura_valida "$caminho_pai"; then
      echo "$pai $caminho_pai"
      return 0
    fi
  done < <(artefato_pais "$id")
  return 0
}

# Irmão de artefato_pai_nao_fresco, pra depende-de-escrita= em vez de
# depende-de=: em vez de exigir leitura válida do pai, exige que o pai
# tenha sido de fato ESCRITO (escrita ou edição bem-sucedida) nesta sessão,
# neste escopo -- reaproveita a mesma marca de edição que
# artefato_ultimo_do_escopo_violado já usa (synthesis_age
# "edicao.<escopo>.<id>", setada em depois-da-acao.sh a cada
# edição). Só leitura nunca satisfaz este gate -- é o ponto: o projeto
# hospedeiro declarou que esta etapa exige ser feita de verdade, não
# só revisitada. Primeiro pai não escrito: stdout "<id-pai>
# <caminho-pai-resolvido>".
artefato_pai_nao_escrito() {
  local caminho_rel="$1"
  local match id escopo pai caminho_pai
  match=$(artefato_casar_caminho "$caminho_rel")
  [[ -z "$match" ]] && return 0
  read -r id escopo <<< "$match"
  while IFS= read -r pai; do
    [[ -z "$pai" ]] && continue
    caminho_pai=$(artefato_caminho_resolvido "$pai" "$escopo")
    [[ -z "$caminho_pai" ]] && continue
    if [[ -z "$(synthesis_age "edicao.${escopo}.${pai}")" ]]; then
      echo "$pai $caminho_pai"
      return 0
    fi
  done < <(artefato_pais_escrita "$id")
  return 0
}

# --- Peça 3 -- ponteiro-só-aponta, com estrita opcional -------------
#
# Shape check propriamente dita é linha_ponteiro_violada, mecânica e
# sem parâmetro de projeto (lib/common.sh). Esta peça só decide A QUAL
# artefato ela se aplica (so-ponteiro=sim, ver artefato_so_ponteiro_modo
# acima) e, no modo "julgamento" (default), cruza com o portão de
# mesmo id (peça 7, portao_por_id) -- sem função própria aqui: o
# cruzamento é feito pelo hook chamador, por id, lendo
# artefato_so_ponteiro_modo e portao_por_id/portao_confirmado juntos.

# --- Peça 4 -- último-da-sequência -----------------------------------
#
# ultimo-do-escopo=sim (peça 2, artefato_ultimo_do_escopo acima) marca
# o id. Duas funções, uma por momento (tempo de edição x tempo de
# commit) -- ambas resolvem (id, escopo) via artefato_casar_caminho,
# único lugar que sabe "qual id, qual escopo".

# Tempo real (pre_edit_safety.sh): casa caminho_rel -> (id, escopo); se
# existir outro id marcado ultimo-do-escopo=sim no MESMO escopo já
# tocado (synthesis_age "edicao.<escopo>.<id-ultimo>" setado) e o
# arquivo atual não É esse id-ultimo -> stdout "<id-ultimo>"; vazio
# caso contrário.
artefato_ultimo_do_escopo_violado() {
  local caminho_rel="$1" match id escopo linha id_ultimo
  match=$(artefato_casar_caminho "$caminho_rel")
  [[ -z "$match" ]] && return 0
  read -r id escopo <<< "$match"
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    artefato_e_comando "$linha" && continue
    id_ultimo=$(artefato_id "$linha")
    [[ "$id_ultimo" == "$id" ]] && continue
    if artefato_ultimo_do_escopo "$id_ultimo" && [[ -n "$(synthesis_age "edicao.${escopo}.${id_ultimo}")" ]]; then
      echo "$id_ultimo"
      return 0
    fi
  done < <(artefatos_linhas)
  return 0
}

# Retrospectivo (pre_commit_hygiene.sh, via EDIT_LOG, formato
# "<timestamp> <caminho>", já em ordem cronológica por ser log de
# append): pra cada entrada, resolve (id, escopo) via
# artefato_casar_caminho; a partir da primeira entrada de um id
# ultimo-do-escopo=sim de um escopo, qualquer entrada seguinte do
# MESMO escopo é sinalizada. Stdout, uma violação por linha:
# "<id-ultimo> <id-desta-entrada> <caminho-desta-entrada>".
artefato_ultimo_violacoes_em_log() {
  local caminho_log="$1"
  [[ -f "$caminho_log" ]] || return 0
  local linha caminho match id escopo
  local -A visto_ultimo=()
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    caminho=$(echo "$linha" | awk '{print $2}')
    [[ -z "$caminho" ]] && continue
    match=$(artefato_casar_caminho "$caminho")
    [[ -z "$match" ]] && continue
    read -r id escopo <<< "$match"
    if [[ -n "${visto_ultimo[$escopo]:-}" ]]; then
      echo "${visto_ultimo[$escopo]} $id $caminho"
      continue
    fi
    if artefato_ultimo_do_escopo "$id"; then
      visto_ultimo[$escopo]="$id"
    fi
  done < "$caminho_log"
}

# --- Peça 5 -- padrão exigido ou proibido ----------------------------
#
# Bloco: <!-- conformidade-padroes-inicio --> / -fim -->.
#
# padrao: <id> tipo=proibido valor=<regex> superficie=<lista-separada-por-virgula> [caminho=<glob>]
# padrao: <id> tipo=exigido-se gatilho=<regex> valor=<regex> superficie=<lista> [caminho=<glob>]
#
# superficie (vocabulário fixo do mecanismo): edicao, edicao-nao-
# versionado (só arquivo ainda sem nenhum commit), commit-mensagem,
# commit-diff, commit-diff-novo (só arquivo novo no commit),
# commit-titulo e commit-corpo-linha (só o gancho nativo do git),
# esquema-embutido, comando (texto de um comando de terminal) e resposta
# (texto final da resposta da IA) -- cada hook chamador decide qual
# recorte de texto corresponde a cada uma; esta peça só guarda a
# declaração e checa texto contra regex, nunca decide sozinha onde
# buscar o texto.
#
# Campos opcionais: ignorar-maiusculas=sim (compara sem diferenciar
# maiúscula de minúscula), acao=perguntar (superficie=comando: pergunta à
# pessoa em vez de bloquear), motivo="<texto>" (mensagem mostrada ao
# bloquear ou perguntar), ate=<regex> (commit-corpo-linha: para de
# checar a partir da primeira linha que bate). Valores especiais de
# valor=, no lugar de uma regex: @emoji (qualquer emoji, pela faixa
# Unicode de has_emoji, lib/common.sh) e @git-status-limpo (só em
# tipo=exigido-se: o repositório em CONVENCAO_CWD não tem nada fora de
# commit).
#
# padrao: <id> tipo=exigido-apos-comando gatilho=<regex-do-comando> valor=<regex> superficie=resposta
#   -- depois que um comando que bate com gatilho= roda com sucesso, a
#   resposta final daquela vez precisa bater com valor= (ex.: etiqueta
#   de entrega na resposta em que o PR é aberto, decisions/0063). Quem
#   reconhece o momento é o comando, nunca palavra da resposta; o
#   esquecimento da etiqueta é barrado no fim da própria resposta.

padroes_linhas() {
  instructions_section "padroes" | grep -E '^padrao:'
}

padrao_linha_por_id() {
  local id="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "$id" ]] && { echo "$linha"; return 0; }
  done < <(padroes_linhas)
}

# Lista (uma por linha) dos ids cuja superficie= (lista separada por
# vírgula) contém a superfície pedida. Comparação por token exato
# (delimitada por vírgula nas duas pontas), nunca substring solta --
# "commit-mensagem" não bate em "commit-mensagem-extra".
padrao_ids_por_superficie() {
  local superficie="$1" linha lista_superficies
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    lista_superficies=$(convencao_campo "$linha" "superficie")
    [[ -z "$lista_superficies" ]] && continue
    if echo ",${lista_superficies}," | grep -qF ",${superficie},"; then
      convencao_primeiro_token "$linha"
    fi
  done < <(padroes_linhas)
}

# Filtro simples de caminho ("*"/"?", via case do bash) -- sem
# {escopo}; peça 5 nunca precisa capturar escopo, só filtrar se o
# padrão se aplica a este caminho.
convencao_caminho_bate_glob() {
  local caminho_rel="$1" glob="$2"
  case "$caminho_rel" in
    $glob) return 0 ;;
    *) return 1 ;;
  esac
}

# 0 = passa, 1 = viola. tipo=proibido viola se texto bate com valor=.
# tipo=exigido-se viola só se texto bate com gatilho= (a regra se
# aplica) E NÃO bate com valor= (o conteúdo exigido está ausente). O
# hook chamador compõe a mensagem de bloqueio citando id/tipo -- esta
# função só devolve o veredito.
# valor= bate com o texto? Regex comum, ou um dos valores especiais
# documentados no topo desta peça.
padrao_valor_bate() {
  local valor="$1" texto="$2" opcao_i="${3:-}"
  case "$valor" in
    @emoji) echo "$texto" | has_emoji ;;
    @git-status-limpo) [[ -z "$(git -C "${CONVENCAO_CWD:-.}" status --porcelain 2>/dev/null)" ]] ;;
    *) echo "$texto" | grep -Eq $opcao_i -- "$valor" ;;
  esac
}

padrao_checar() {
  local id="$1" texto="$2" linha tipo valor gatilho
  linha=$(padrao_linha_por_id "$id")
  [[ -z "$linha" ]] && return 0
  tipo=$(convencao_campo "$linha" "tipo")
  valor=$(convencao_campo "$linha" "valor")
  local opcao_i=""
  [[ "$(convencao_campo "$linha" "ignorar-maiusculas")" == "sim" ]] && opcao_i="-i"
  case "$tipo" in
    proibido)
      [[ -n "$valor" ]] || return 0
      padrao_valor_bate "$valor" "$texto" "$opcao_i" && return 1
      return 0
      ;;
    exigido-se)
      gatilho=$(convencao_campo "$linha" "gatilho")
      [[ -n "$gatilho" && -n "$valor" ]] || return 0
      echo "$texto" | grep -Eq $opcao_i -- "$gatilho" || return 0
      padrao_valor_bate "$valor" "$texto" "$opcao_i" && return 0
      return 1
      ;;
    *)
      return 0
      ;;
  esac
}

# --- tipo=exigido-apos-comando: marca "comando rodou, falta a resposta" --
# Uma marca por id, na pasta desta sessão. Gravada depois do comando
# (depois-da-acao.sh), conferida e apagada no fim da resposta
# (fim-da-resposta-padroes.sh).
apos_comando_dir() { echo "${SESSION_STATE_DIR}/apos-comando"; }

# Ids de padrão tipo=exigido-apos-comando cujo gatilho= bate com o comando.
padroes_apos_comando_disparados() {
  local comando="$1" linha gatilho
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_campo "$linha" "tipo")" == "exigido-apos-comando" ]] || continue
    gatilho=$(convencao_campo "$linha" "gatilho")
    [[ -z "$gatilho" ]] && continue
    printf '%s\n' "$comando" | grep -Eq -- "$gatilho" && convencao_primeiro_token "$linha"
  done < <(padroes_linhas)
}

apos_comando_marcar() { mkdir -p "$(apos_comando_dir)" && : > "$(apos_comando_dir)/$1"; }
apos_comando_pendentes() { local d; d=$(apos_comando_dir); [[ -d "$d" ]] && ls -1 "$d" 2>/dev/null; }
apos_comando_limpar() { rm -f -- "$(apos_comando_dir)/$1"; }

# absoluto=sim marca a declaração como nunca destravável por
# AUTORIZO-TRAVA -- mesma categoria já usada, antes desta peça
# existir, por fatos de texto como emoji e pureza de esquema de dado.
# Ausente (default) = a declaração respeita AUTORIZO-TRAVA normalmente,
# como quase toda trava deste módulo.
padrao_absoluto() {
  local id="$1" linha
  linha=$(padrao_linha_por_id "$id")
  [[ -z "$linha" ]] && return 1
  [[ "$(convencao_campo "$linha" "absoluto")" == "sim" ]]
}

# Veredito final de uma declaração, já considerando autorização: 0 =
# passa (não viola, OU viola mas não é absoluto e a sessão está
# autorizada), 1 = bloqueia. Centraliza "toda declaração aceita
# AUTORIZO-TRAVA, exceto a que o projeto marcar absoluto=sim" num
# lugar só -- o hook chamador nunca decide isso por conta própria, e
# não importa em que ponto do script esta função é chamada (trava_liberada
# é consultada aqui dentro, não depende de um portão de autorização já
# ter rodado antes).
padrao_aplicar() {
  local id="$1" texto="$2"
  padrao_checar "$id" "$texto" && return 0
  { ! padrao_absoluto "$id" && trava_liberada "padrão '$id'"; } && return 0
  return 1
}

# --- Peça 6 -- sincronia de estado -----------------------------------
#
# Bloco: <!-- conformidade-sincronia-estado-inicio --> / -fim -->.
#
# sincronia: quando=<id-artefato> toca=<caminho-fixo-sem-template> [sinal=<regex>]
#
# toca= é caminho literal (sem {escopo}); se o projeto quiser capturar
# escopo no destino, escreve o caminho já resolvido. sinal= opcional:
# ausente -> "vazio"/"não-vazio" é "o artefato não existe"/"existe";
# presente -> "vazio" é "o recorte relevante do conteúdo não bate com
# sinal".

sincronias_linhas() {
  instructions_section "sincronia-estado" | grep -E '^sincronia:'
}

# old_texto/new_texto já extraídos pelo chamador (disco pré-edição +
# conteúdo novo, pra escrita; trecho antigo/trecho novo, pra edição; HEAD:$f + :$f
# staged, pra commit). Aplica sinal (ou ausência, por existência/
# tamanho); se a transição (vazio -> não-vazio OU não-vazio -> vazio)
# aconteceu E o destino ainda não foi tocado nesta sessão
# (synthesis_age "edicao.$(path_key <toca>)" vazio) -> stdout <toca>;
# senão vazio.
sincronia_destino_pendente() {
  local linha="$1" old_texto="$2" new_texto="$3"
  local toca sinal old_vazio new_vazio
  toca=$(convencao_campo "$linha" "toca")
  [[ -z "$toca" ]] && return 0
  sinal=$(convencao_campo "$linha" "sinal")
  if [[ -n "$sinal" ]]; then
    echo "$old_texto" | grep -Eq "$sinal" && old_vazio=false || old_vazio=true
    echo "$new_texto" | grep -Eq "$sinal" && new_vazio=false || new_vazio=true
  else
    [[ -z "$old_texto" ]] && old_vazio=true || old_vazio=false
    [[ -z "$new_texto" ]] && new_vazio=true || new_vazio=false
  fi
  if [[ "$old_vazio" != "$new_vazio" ]] && [[ -z "$(synthesis_age "edicao.$(path_key "$toca")")" ]]; then
    echo "$toca"
  fi
}

# Resolve quando= (via artefato_casar_caminho) contra caminho_rel;
# roda sincronia_destino_pendente pra toda linha de sincronia cujo
# quando= bateu com o id resolvido; junta os stdout (uma linha por
# destino pendente).
sincronia_pendentes_para_arquivo() {
  local caminho_rel="$1" old_texto="$2" new_texto="$3"
  local match id escopo linha quando resultado
  match=$(artefato_casar_caminho "$caminho_rel")
  [[ -z "$match" ]] && return 0
  read -r id escopo <<< "$match"
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    quando=$(convencao_campo "$linha" "quando")
    [[ "$quando" == "$id" ]] || continue
    resultado=$(sincronia_destino_pendente "$linha" "$old_texto" "$new_texto")
    [[ -n "$resultado" ]] && echo "$resultado"
  done < <(sincronias_linhas)
}

# --- Peça 7 -- portão de julgamento com veredito e confirmação ------
#
# Bloco: <!-- conformidade-portoes-julgamento-inicio --> / -fim -->.
#
# portao: <id> gatilho=<caminho-modelo-com-{escopo}> pergunta="<texto livre>" confirmacao="<frase exata>" [salvo-se-tocado=<id>[,<id>...]] [gatilho-exceto=<id>[,<id>...]]
# portao: <id> gatilho-contagem=<caminho-modelo-com-{escopo}> minimo=<N> pergunta="<texto livre>" confirmacao="<frase exata>"
#
# Primeira forma (tempo de edição) reaproveita artefato_regex_caminho/
# artefato_casar_caminho -- mesma gramática de template da peça 2.
# gatilho-exceto=<id,...> refere-se a ids de ARTEFATO (peça 2, campo
# caminho=), nunca a outro portão.

portoes_linhas() {
  instructions_section "portoes-julgamento" | grep -E '^portao:'
}

portao_por_id() {
  local id="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "$id" ]] && { echo "$linha"; return 0; }
  done < <(portoes_linhas)
}

# "caminho" | "contagem" | "" (id inexistente ou sem nenhum dos dois campos).
portao_gatilho_tipo() {
  local id="$1" linha
  linha=$(portao_por_id "$id")
  [[ -z "$linha" ]] && return 0
  if [[ -n "$(convencao_campo "$linha" "gatilho-contagem")" ]]; then
    echo "contagem"
  elif [[ -n "$(convencao_campo "$linha" "gatilho")" ]]; then
    echo "caminho"
  fi
}

# Stdout, um id por linha, de TODO portão tipo-caminho cujo gatilho
# bate com caminho_rel e cujo gatilho-exceto NÃO bate -- vários
# portões podem disparar juntos na mesma edição (ao contrário de
# artefato, aqui não é "primeiro que bate vence": itens 13/14-15/16 já
# coexistem hoje na mesma edição, de propósito).
portao_casar_arquivo() {
  local caminho_rel="$1"
  local linha id gatilho regex exceto_lista exceto_id
  local exceto_linha exceto_modelo exceto_regex bate_exceto
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    gatilho=$(convencao_campo "$linha" "gatilho")
    [[ -z "$gatilho" ]] && continue
    regex=$(artefato_regex_caminho "$gatilho")
    [[ -z "$regex" ]] && continue
    [[ "$caminho_rel" =~ $regex ]] || continue
    id=$(convencao_primeiro_token "$linha")
    exceto_lista=$(convencao_campo "$linha" "gatilho-exceto")
    bate_exceto=false
    if [[ -n "$exceto_lista" ]]; then
      while IFS= read -r exceto_id; do
        [[ -z "$exceto_id" ]] && continue
        exceto_linha=$(artefato_linha_por_id "$exceto_id")
        [[ -z "$exceto_linha" ]] && continue
        exceto_modelo=$(convencao_campo "$exceto_linha" "caminho")
        [[ -z "$exceto_modelo" ]] && continue
        exceto_regex=$(artefato_regex_caminho "$exceto_modelo")
        if [[ "$caminho_rel" =~ $exceto_regex ]]; then
          bate_exceto=true
          break
        fi
      done < <(echo "$exceto_lista" | tr ',' '\n')
    fi
    $bate_exceto && continue
    echo "$id"
  done < <(portoes_linhas)
}

# salvo-se-tocado satisfeito: algum dos ids listados, no MESMO escopo,
# já foi tocado nesta sessão (synthesis_age "edicao.<escopo>.<id>"
# setado).
portao_suprimido() {
  local id="$1" escopo="$2" linha lista salvo_id
  linha=$(portao_por_id "$id")
  [[ -z "$linha" ]] && return 1
  lista=$(convencao_campo "$linha" "salvo-se-tocado")
  [[ -z "$lista" ]] && return 1
  while IFS= read -r salvo_id; do
    [[ -z "$salvo_id" ]] && continue
    [[ -n "$(synthesis_age "edicao.${escopo}.${salvo_id}")" ]] && return 0
  done < <(echo "$lista" | tr ',' '\n')
  return 1
}

# Tempo de commit: conta, entre os arquivos staged (git diff --cached
# --name-only, em cwd), quantos batem com o template de
# gatilho-contagem=, agrupando por {escopo} resolvido. Stdout, um
# escopo por linha, pra cada escopo com contagem >= minimo= (default 1
# se minimo= ausente).
portao_contagem_excedida() {
  local id="$1" cwd="$2"
  local linha modelo minimo regex caminho escopo
  linha=$(portao_por_id "$id")
  [[ -z "$linha" ]] && return 0
  modelo=$(convencao_campo "$linha" "gatilho-contagem")
  [[ -z "$modelo" ]] && return 0
  minimo=$(convencao_campo "$linha" "minimo")
  [[ -z "$minimo" ]] && minimo=1
  regex=$(artefato_regex_caminho "$modelo")
  [[ -z "$regex" ]] && return 0
  local -A contagem=()
  while IFS= read -r caminho; do
    [[ -z "$caminho" ]] && continue
    if [[ "$caminho" =~ $regex ]]; then
      escopo="${BASH_REMATCH[1]}"
      contagem[$escopo]=$(( ${contagem[$escopo]:-0} + 1 ))
    fi
  done < <(git -C "$cwd" diff --cached --name-only 2>/dev/null)
  for escopo in "${!contagem[@]}"; do
    [[ "${contagem[$escopo]}" -ge "$minimo" ]] && echo "$escopo"
  done
}

portao_confirmado() {
  local id="$1"
  confirmation_confirmed "portao.${id}"
}

# Stdout "<frase>|portao.<id>" por portão com confirmacao= não vazia --
# fonte dos pares que mensagem-da-pessoa.sh percorre pra gravar cada
# confirmação pontual, em vez de uma tabela fixa escrita à mão.
portoes_frases_declaradas() {
  local linha id frase
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    id=$(convencao_primeiro_token "$linha")
    frase=$(convencao_campo "$linha" "confirmacao")
    [[ -n "$frase" ]] && echo "${frase}|portao.${id}"
  done < <(portoes_linhas)
}

# --- Peça 8 -- branch protegida, por papel --------------------------
#
# Bloco: <!-- conformidade-branches-protegidas-inicio --> / -fim -->.
#
# branch-protegida: <nome> [papel=integracao|estavel]
#
# Toda branch protegida (com ou sem papel): nunca reescrita (rebase,
# commit --amend, reset --hard, push --force), nunca recebe commit
# direto -- só merge --no-ff. papel=integracao acrescenta: merge nela
# sempre usa --no-ff, exige PR já existente com origem na branch
# mesclada, worktree nova a partir dela usa "origin/<nome>" em vez da
# ref local (evita nascer atrasada). papel=estavel acrescenta: nunca é
# base direta de PR (só recebe conteúdo da branch de integração, por
# decisão separada, fora do que este módulo mecaniza). Papel ausente =
# branch protegida sem nenhum desses dois reforços extras.

branches_protegidas_linhas() {
  instructions_section "branches-protegidas" | grep -E '^branch-protegida:'
}

# frase-sobrescrever: <FRASE> -- linha opcional no mesmo bloco: outra
# frase aceita, além da padrão do módulo
# (AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA), pra liberar reescrita ou
# commit direto numa branch protegida. Uma por linha.
frases_sobrescrever_declaradas() {
  instructions_section "branches-protegidas" | grep -E '^frase-sobrescrever:' | sed -E 's/^frase-sobrescrever:[[:space:]]*//; s/[[:space:]]+$//'
}

# Regras de fluxo de git opcionais, no mesmo bloco, uma por linha:
#   pr-exige-revisao: sim
#     -- abrir PR exige uma revisão (/revisar-pr) registrada depois da
#        última edição da sessão.
#   reescrita-exige-investigacao: regex="<regex de comandos>"
#     -- reescrever histórico exige, antes, algum comando que bata com a
#        regex já ter sido rodado nesta sessão (registro de comandos).
regra_git_campo() {
  local nome="$1" campo="$2" linha
  linha=$(instructions_section "branches-protegidas" | grep -E "^${nome}:" | head -n 1)
  [[ -z "$linha" ]] && return 0
  if [[ -n "$campo" ]]; then
    convencao_campo "$linha" "$campo"
  else
    echo "$linha" | sed -E "s/^${nome}:[[:space:]]*//; s/[[:space:]]+$//"
  fi
}

branch_protegida_nome() {
  convencao_primeiro_token "$1"
}

branch_protegida_linha_por_nome() {
  local nome="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(branch_protegida_nome "$linha")" == "$nome" ]] && { echo "$linha"; return 0; }
  done < <(branches_protegidas_linhas)
}

branch_e_protegida() {
  local nome="$1"
  [[ -n "$(branch_protegida_linha_por_nome "$nome")" ]]
}

# Lista (uma por linha) de todo nome de branch protegida declarado --
# usado só pra exibir num lembrete, nunca pra decidir bloqueio (isso é
# sempre branch_e_protegida, contra UM nome por vez).
branches_protegidas_nomes() {
  local linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    branch_protegida_nome "$linha"
  done < <(branches_protegidas_linhas)
}

# Nome da branch declarada com o papel pedido -- vazio se nenhuma
# branch tiver esse papel (mecanismo que depende dele simplesmente não
# aciona nada).
branch_do_papel() {
  local papel="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_campo "$linha" "papel")" == "$papel" ]] && { branch_protegida_nome "$linha"; return 0; }
  done < <(branches_protegidas_linhas)
}

# --- A própria tarefa (decisions/0064, decisions/0065) ---------------
#
# A tarefa é a branch atual. O que ela já fez -- em commit, em PR, ou
# ainda não salvo -- é tudo o que está entre o ponto onde ela saiu da
# branch de integração e a pasta de trabalho agora. Esse ponto
# acompanha um rebase sozinho.

# Branch de integração usada pra achar o começo da tarefa: a declarada
# com papel=integracao (peça 8); sem declaração, a branch padrão do
# remoto (origin/HEAD). Vazio se nenhuma existir.
branch_integracao_da_tarefa() {
  local dir="${1:-.}" b
  b=$(branch_do_papel "integracao")
  if [[ -z "$b" ]]; then
    b=$(git -C "$dir" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)
    b="${b#origin/}"
  fi
  echo "$b"
}

# Commit onde a tarefa saiu da branch de integração (a versão do remoto
# primeiro, se existir). Vazio se não há branch de integração, se a
# pasta já está nela, ou se não há ponto em comum.
tarefa_inicio() {
  local dir="${1:-.}" integ atual ref inicio
  integ=$(branch_integracao_da_tarefa "$dir")
  [[ -z "$integ" ]] && return 0
  atual=$(git -C "$dir" branch --show-current 2>/dev/null)
  [[ "$atual" == "$integ" ]] && return 0
  for ref in "origin/${integ}" "$integ"; do
    git -C "$dir" rev-parse --verify -q "$ref" >/dev/null || continue
    inicio=$(git -C "$dir" merge-base HEAD "$ref" 2>/dev/null)
    [[ -n "$inicio" ]] && { echo "$inicio"; return 0; }
  done
}

# Todo arquivo que a tarefa mexeu, salvo em commit ou não: commits da
# tarefa, mudança ainda fora do commit, e arquivo novo ainda fora do
# controle de versão. Um caminho por linha, relativo à raiz.
tarefa_arquivos_alterados() {
  local dir="${1:-.}" inicio
  inicio=$(tarefa_inicio "$dir")
  {
    git -C "$dir" diff --name-only "${inicio:-HEAD}" 2>/dev/null
    git -C "$dir" ls-files --others --exclude-standard --full-name 2>/dev/null
  } | sort -u
}

# --- Peça 9 -- pendência resolvida vira ponteiro ----------------------
#
# Bloco: <!-- conformidade-pendencias-resolvidas-inicio --> / -fim -->.
#
# pendencia-resolvida: <id> quando=<id-artefato-de-caminho> marcador=<regex-da-linha-de-item-resolvido>
#
# quando= referencia um id já declarado via peça 2 (artefato tipo-
# caminho, nunca tipo-comando -- documento de pendências, de módulo ou
# de raiz). Tempo de commit: para cada arquivo staged que bate com o
# template de quando=, compara o conteúdo antigo (HEAD) com o novo
# (staged); toda linha do novo que bate com marcador= e não existia,
# idêntica, no antigo, é um item recém-marcado como resolvido -- essa
# linha passa pela mesma checagem de forma que a peça 3 já usa
# (linha_ponteiro_violada, lib/common.sh): "- " sem link markdown e
# mais de 200 caracteres é resumo duplicado, não ponteiro curto.

pendencias_resolvidas_linhas() {
  instructions_section "pendencias-resolvidas" | grep -E '^pendencia-resolvida:'
}

# Stdout, uma violação por linha: "<caminho> <id> <linha-violadora>".
pendencias_resolvidas_violacoes_commit() {
  local cwd="$1"
  local linha id quando_id marcador artefato_linha modelo regex caminho texto_antigo texto_novo linha_nova
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    id=$(convencao_primeiro_token "$linha")
    quando_id=$(convencao_campo "$linha" "quando")
    marcador=$(convencao_campo "$linha" "marcador")
    [[ -z "$quando_id" || -z "$marcador" ]] && continue
    artefato_linha=$(artefato_linha_por_id "$quando_id")
    modelo=$(artefato_campo "$artefato_linha" "caminho")
    [[ -z "$modelo" ]] && continue
    regex=$(artefato_regex_caminho "$modelo")
    [[ -z "$regex" ]] && continue
    while IFS= read -r caminho; do
      [[ -z "$caminho" ]] && continue
      [[ "$caminho" =~ $regex ]] || continue
      texto_antigo=$(git -C "$cwd" show "HEAD:$caminho" 2>/dev/null)
      texto_novo=$(git -C "$cwd" show ":$caminho" 2>/dev/null)
      while IFS= read -r linha_nova; do
        [[ -z "$linha_nova" ]] && continue
        echo "$texto_antigo" | grep -Fxq -- "$linha_nova" && continue
        linha_ponteiro_violada "$linha_nova" && echo "$caminho $id $linha_nova"
      done < <(echo "$texto_novo" | grep -E -- "$marcador")
    done < <(git -C "$cwd" diff --cached --name-only 2>/dev/null)
  done < <(pendencias_resolvidas_linhas)
}

# --- Peça 10 -- pasta de trabalho separada (worktree) -----------------
#
# Bloco: <!-- conformidade-worktree-inicio --> / -fim -->.
#
# worktree: pasta caminho=<pasta, relativa à raiz do projeto, onde cada worktree nasce>
# worktree: obrigatoria caminho=<glob-da-pasta-de-trabalho>
# worktree: antes-de-remover se-existir=<caminho-relativo-dentro-da-worktree> comando="<comando>"
#
# pasta: onde criar-pasta-de-tarefa.sh cria cada worktree, relativa à
# pasta principal do repositório. obrigatoria: escrita de arquivo e troca de branch só
# dentro de uma pasta cujo caminho bate com o glob. antes-de-remover: ao remover uma
# worktree, se o arquivo declarado existir dentro dela, roda o comando
# na pasta desse arquivo (ex.: parar um processo de fundo que trava a
# pasta). Sem o bloco, nada disso aciona.

worktree_linhas() {
  instructions_section "worktree" | grep -E '^worktree:'
}

worktree_pasta_rel() {
  local linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "pasta" ]] && { convencao_campo "$linha" "caminho"; return 0; }
  done < <(worktree_linhas)
}

# Caminho completo da pasta de tarefas declarada; vazio sem declaração.
worktree_pasta() {
  local rel
  rel=$(worktree_pasta_rel)
  [[ -z "$rel" ]] && return 0
  resolve_path_string "$HOST_PROJECT_DIR" "$rel"
}

worktree_obrigatoria_glob() {
  local linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "obrigatoria" ]] && { convencao_campo "$linha" "caminho"; return 0; }
  done < <(worktree_linhas)
}

# Roda, pra uma worktree prestes a ser removida, cada "antes-de-remover"
# declarado cujo arquivo existe dentro dela. Stdout: uma linha por
# comando rodado.
worktree_rodar_antes_de_remover() {
  local wt="$1" linha rel cmd alvo
  [[ -d "$wt" ]] || return 0
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "antes-de-remover" ]] || continue
    rel=$(convencao_campo "$linha" "se-existir")
    cmd=$(convencao_campo "$linha" "comando")
    [[ -z "$rel" || -z "$cmd" ]] && continue
    alvo="${wt}/${rel}"
    [[ -e "$alvo" ]] || continue
    (cd "$(dirname "$alvo")" && bash -c "$cmd") >/dev/null 2>&1
    echo "$cmd em $(dirname "$alvo")"
  done < <(worktree_linhas)
}

# --- Peça 11 -- lembretes declarados ---------------------------------
#
# Bloco: <!-- conformidade-lembretes-inicio --> / -fim -->.
#
# lembrete: <momento> texto="<texto livre>"
#
# momento (vocabulário fixo do mecanismo): compactacao (logo depois de
# a ferramenta de IA resumir a conversa), pos-merge (depois de um push na
# branch de integração ou de um "gh pr merge"). Texto sempre do projeto
# hospedeiro; sem lembrete declarado, nada é mostrado.

lembretes_de() {
  local momento="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "$momento" ]] || continue
    convencao_campo "$linha" "texto"
  done < <(instructions_section "lembretes" | grep -E '^lembrete:')
}

# --- Peça 12 -- chamada: como o projeto chama o módulo ----------------
#
# Bloco: <!-- conformidade-chamada-inicio --> / -fim -->.
#
# estado: <pasta, relativa à raiz do projeto, onde o módulo guarda o que cada sessão leu, editou e autorizou>
# campo: <nome do dado no módulo> <expressão jq que acha esse dado na entrada recebida>
# acao: <tipo de ação do módulo> <nome da ação na ferramenta>[ <outro nome>...]
# saida: <momento> <expressão jq que monta a saída, usando $texto>
#
# Única ligação entre a ferramenta de IA do projeto e o módulo: o módulo
# não conhece formato de entrada, nome de ação nem formato de saída de
# ferramenta nenhuma -- tudo isso é declarado aqui pelo projeto. Nomes
# de dado: ver entrada() em lib/common.sh. Tipos de ação: terminal, ler,
# escrever (arquivo inteiro), editar (trecho de arquivo), buscar
# (texto dentro de arquivos), listar (arquivos pelo nome), chamar
# (outro assistente), livre (nenhuma checagem); ação sem tipo declarado passa só pelas checagens
# que valem pra qualquer ação. Momentos de saída: perguntar (pedir
# confirmação à pessoa antes da ação) e o nome de cada gancho que avisa
# algo à IA (depois-da-acao, depois-de-entrar-na-pasta-de-tarefa,
# conversa-resumida, mensagem-da-pessoa); sem formato declarado, o
# aviso sai como texto puro, e perguntar vira bloqueio.

declare -gA CHAMADA_CAMPO=() CHAMADA_ACAO=() CHAMADA_SAIDA=()
CHAMADA_ESTADO=""

chamada_linhas() {
  instructions_section "chamada" | tr -d '\r'
}

# Lê o bloco uma vez, no próprio processo do gancho (nunca dentro de
# subshell, senão o que foi lido se perde), e guarda nas tabelas acima.
chamada_carregar() {
  local linha prefixo nome resto n
  instructions_file_relpath_cru >/dev/null
  while IFS= read -r linha; do
    read -r prefixo nome resto <<< "$linha"
    [[ -z "$nome" ]] && continue
    case "$prefixo" in
      estado:) CHAMADA_ESTADO="$nome" ;;
      campo:) [[ -n "$resto" ]] && CHAMADA_CAMPO[$nome]="$resto" ;;
      acao:) for n in $resto; do CHAMADA_ACAO[$n]="$nome"; done ;;
      saida:) [[ -n "$resto" ]] && CHAMADA_SAIDA[$nome]="$resto" ;;
    esac
  done < <(chamada_linhas)
}

chamada_estado() { printf '%s' "$CHAMADA_ESTADO"; }

# Tipo de ação do módulo pro nome de ação recebido; vazio se não
# declarado.
chamada_tipo_da_acao() {
  [[ -z "$1" ]] && return 0
  printf '%s' "${CHAMADA_ACAO[$1]}"
}

# Pros vigias do git e pros scripts de consulta, que não recebem a
# pasta do projeto de quem os chama: a raiz do projeto é a pasta
# principal do repositório git da pasta indicada (a mesma em qualquer
# worktree dele).
raiz_do_projeto_pelo_git() {
  local pasta="${1:-.}" comum
  comum=$(git -C "$pasta" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return 0
  [[ -z "$comum" ]] && return 0
  dirname "$comum"
}

# --- Peça 13 -- julgamentos por IA -----------------------------------
#
# Bloco: <!-- conformidade-julgamentos-inicio --> / -fim -->.
#
# julgamento: <id> momento=<edicao|commit|resposta>[,...] pergunta="<texto; resposta sim bloqueia>" [caminho=<glob>] [exceto-caminho=<glob>[,<glob>...]] [contexto=tarefa|cadeia[,...]]
#
# Pergunta que só entendimento responde (tom, coerência, repetição...)
# nunca vira script: quem responde é a IA do projeto, seguindo
# assistentes/juiz.md, no momento declarado. Esta peça só diz quais
# perguntas valem pra um momento e, na edição, pra um arquivo (caminho
# relativo à raiz da pasta de trabalho). contexto=tarefa: o juiz olha o
# que a tarefa já fez (git, desde o começo da tarefa); contexto=cadeia:
# o juiz lê os documentos de que o arquivo depende (scripts/cadeia.sh).

julgamentos_linhas() {
  instructions_section "julgamentos" | tr -d '\r' | grep -E '^julgamento:'
}

# Stdout, um por linha:
# "<id> | <pergunta> | vale pra: <glob> | exceto: <globs> | contexto: <...>".
julgamentos_para() {
  local momento="$1" rel="$2" linha momentos glob exceto g vale
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    momentos=$(convencao_campo "$linha" "momento")
    [[ ",${momentos}," == *",${momento},"* ]] || continue
    glob=$(convencao_campo "$linha" "caminho")
    exceto=$(convencao_campo "$linha" "exceto-caminho")
    if [[ -n "$rel" ]]; then
      if [[ -n "$glob" ]] && ! convencao_caminho_bate_glob "$rel" "$glob"; then continue; fi
      vale=true
      while IFS= read -r g; do
        [[ -n "$g" ]] && convencao_caminho_bate_glob "$rel" "$g" && vale=false
      done < <(printf '%s\n' "$exceto" | tr ',' '\n')
      $vale || continue
    fi
    printf '%s | %s | vale pra: %s | exceto: %s | contexto: %s\n' \
      "$(convencao_primeiro_token "$linha")" "$(convencao_campo "$linha" "pergunta")" \
      "${glob:-todo arquivo}" "${exceto:-nenhum}" "$(convencao_campo "$linha" "contexto")"
  done < <(julgamentos_linhas)
}

# --- Peça 14 -- gabaritos de texto, por momento -----------------------
#
# Bloco: <!-- conformidade-gabaritos-inicio --> / -fim -->.
#
# gabarito: <momento> caminho=<arquivo> [secao=<regex>]
#
# momento (vocabulário fixo do mecanismo): commit (mensagem de commit),
# pr (corpo do PR). caminho=: arquivo do projeto, relativo à pasta
# principal do repositório (HOST_PROJECT_DIR) ou absoluto -- nunca um
# caminho escrito no módulo, nunca procurado na pasta de trabalho da
# tarefa. secao=: regex que reconhece, no gabarito, as linhas de título
# de seção; cada uma precisa aparecer, literal, no texto do momento.
# Sem gabarito declarado pro momento, nada aciona -- o módulo não guarda
# gabarito nenhum (decisions/0070).

gabarito_linha() {
  local momento="$1" linha
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$(convencao_primeiro_token "$linha")" == "$momento" ]] && { echo "$linha"; return 0; }
  done < <(instructions_section "gabaritos" | tr -d '\r' | grep -E '^gabarito:')
}

# Caminho completo do gabarito declarado pro momento; vazio sem
# declaração.
gabarito_caminho() {
  local rel
  rel=$(normalize_path "$(convencao_campo "$(gabarito_linha "$1")" "caminho")")
  [[ -z "$rel" ]] && return 0
  if [[ "$rel" == /* || "$rel" =~ ^[A-Za-z]:/ ]]; then
    echo "$rel"
  else
    resolve_path_string "$HOST_PROJECT_DIR" "$rel"
  fi
}

# Linhas de título de seção do gabarito do momento (as que batem com
# secao=), uma por linha; vazio sem secao= declarado ou sem o arquivo.
gabarito_secoes() {
  local momento="$1" arquivo regex
  regex=$(convencao_campo "$(gabarito_linha "$momento")" "secao")
  [[ -z "$regex" ]] && return 0
  arquivo=$(gabarito_caminho "$momento")
  [[ -f "$arquivo" ]] || return 0
  tr -d '\r' < "$arquivo" | grep -E -- "$regex"
}

# Primeira condição que falta pro momento, contra o texto dele (a
# mensagem do commit, o corpo do PR). Stdout, uma linha:
# "ausente <arquivo>" | "sem-leitura <arquivo>" | "sem-secao <linha>";
# vazio se tudo certo, ou sem gabarito declarado pro momento. Leitura
# válida (lib/common.sh) do arquivo da pasta principal ou do mesmo
# arquivo na árvore onde a sessão trabalha.
gabarito_pendencia() {
  local momento="$1" texto="$2" arquivo secao
  arquivo=$(gabarito_caminho "$momento")
  [[ -z "$arquivo" ]] && return 0
  [[ -f "$arquivo" ]] || { echo "ausente $arquivo"; return 0; }
  if ! leitura_valida "$(na_arvore_atual "$arquivo")" && ! leitura_valida "$arquivo"; then
    echo "sem-leitura $arquivo"
    return 0
  fi
  while IFS= read -r secao; do
    [[ -z "$secao" ]] && continue
    printf '%s\n' "$texto" | grep -qF -- "$secao" || { echo "sem-secao $secao"; return 0; }
  done < <(gabarito_secoes "$momento")
}

# Inicia o módulo pra quem não é chamado pela ferramenta de IA (vigias
# do git, scripts/cadeia.sh, scripts/consulta.sh): a raiz do projeto
# vem do git da pasta indicada, e o arquivo de declaração, da chave
# conformidade.declaracoes -- lida uma vez, aqui.
iniciar_pelo_git() {
  HOST_PROJECT_DIR=$(raiz_do_projeto_pelo_git "${1:-.}")
  unset DECLARACOES_RELPATH
  instructions_file_relpath_cru >/dev/null
}

# --- Peça 15 -- comandos permitidos no terminal (decisions/0074) -----
#
# Bloco: <!-- conformidade-terminal-permitido-inicio --> / -fim -->.
#
# permitido: <forma>
#
# Forma: palavras; <valor> = uma palavra que não começa com "-";
# <resto> (só no fim) = qualquer palavra até o fim. Declarado o bloco,
# todo pedaço de todo comando de terminal (de quem não é assistente do
# módulo) precisa bater com uma forma; sem o bloco, nada muda.

terminal_permitido_formas() {
  instructions_section "terminal-permitido" | tr -d '\r' | sed -n 's/^permitido:[[:space:]]*//p' | sed 's/[[:space:]]*$//'
}

# --- Peça 16 -- caminhos protegidos (decisions/0075) ------------------
#
# Bloco: <!-- conformidade-protegidos-inicio --> / -fim -->.
#
# protegido: <caminho>
#
# Caminho absoluto, com "~", ou relativo à pasta principal do projeto;
# arquivo ou pasta (vale tudo dentro). A IA nunca escreve nem cita no
# terminal um caminho protegido -- só a pessoa decide. Além desses, o
# módulo protege sempre a própria pasta, o arquivo de declaração do
# projeto e a configuração e os vigias do git.

protegidos_declarados() {
  instructions_section "protegidos" | tr -d '\r' | sed -n 's/^protegido:[[:space:]]*//p' | sed 's/[[:space:]]*$//'
}
