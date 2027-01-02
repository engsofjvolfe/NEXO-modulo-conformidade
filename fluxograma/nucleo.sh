#!/bin/bash
# nucleo.sh -- peça 17, fluxograma caixa a caixa (decisions/0091).
#
# O projeto declara o fluxograma no bloco "conformidade-fluxograma" do
# arquivo de regras (variável FLUXOGRAMA_REGRAS). A IA faz o que as caixas
# já alcançadas declaram em faz=; o resto é barrado antes de acontecer.
# Cada caixa passa quando as verificações de cumprida= valem e, se tem
# pergunta=, quando a pessoa confirma; depois=, as caixas de que ela
# depende. Mudança no que é de uma caixa já passada reabre ela e as que
# dependem dela.
#
# Andamento: o progresso das caixas, por branch. A sessão segue o
# andamento em que está até ele terminar, mesmo numa pasta de outra branch;
# terminado, ela passa, na mensagem seguinte da pessoa, ao da branch da
# pasta. Lugar: a pasta de trabalho e a branch dela, de onde saem os fatos.
#
# Vocabulário: cada ação (acoes/<nome>.sh) e cada verificação
# (verificacoes/<nome>.sh) é um arquivo, carregado pela lista da pasta;
# no nome da função, "-" do nome do arquivo vira "_".
#
# Contrato de uma ação <nome>:
#   FX_ELEMENTOS_<nome>  os tipos de elemento que ela julga;
#   fx_acao_<nome> <alvo> <tipo> <valor>  0 = cobre o elemento;
#   e, se ela vê o que mudou depois da ação:
#   FX_EFEITO_<nome>  o tipo do elemento de cada mudança;
#   fx_acao_<nome>_retrato  linhas "<chave><TAB><marca>" do que ela vê
#     agora -- mudança é chave nova, que sumiu ou com outra marca; 1 = não
#     conseguiu olhar agora, e a conferência dela fica pra próxima vez;
#   FX_RETRATO_NO_FIM_<nome>=sim  ela só olha no fim da resposta;
#   fx_acao_<nome>_texto <valor>  o texto do elemento, pra pessoa;
#   FX_ACAO_SEM_ALVO_<nome>=sim  ela não leva alvo: caixa que declara um é
#     recusada na configuração.
# Contrato de uma verificação <nome>:
#   fx_verificacao_<nome> <alvo> <desde>  fx_sim <prova> ou fx_nao <o que
#     falta>; <desde> é a hora (ns) em que a caixa ficou atual;
#   FX_CONFERE_DEPOIS_<nome>=sim  ela continua conferida depois de a caixa
#     passar: se deixa de valer, a caixa reabre;
#   FX_VERIFICACAO_SEM_ALVO_<nome>=sim  ela não leva alvo.
# O núcleo oferece às unidades: fx_caminho_bate, fx_forma_bate,
# fx_palavras_do_elemento (em FX_EL_PALAVRAS), fx_programa, fx_mudados,
# fx_arquivos, fx_commits_do_trabalho, fx_lidos, fx_comandos,
# fx_primeiro_que_bate, fx_sim, fx_nao, fx_git, FX_ARVORE, FX_BRANCH,
# FX_PARTIDA.
#
# Elemento: "<tipo><TAB><valor>", terminado em NUL (o valor pode ter
# quebra de linha) -- ler (arquivo), procurar (pasta), escrever (arquivo),
# comando (palavras separadas por FX_US), acao (nome), nao-reconhecido, e
# o tipo de efeito de cada ação. Caminho é relativo à raiz da pasta de
# trabalho, ou absoluto fora dela.

FX_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FX_SCRIPT="$FX_DIR/fluxograma.sh"
FX_US=$'\x1f'
FX_BLOCO_INICIO='<!-- conformidade-fluxograma-inicio -->'
FX_BLOCO_FIM='<!-- conformidade-fluxograma-fim -->'
FX_FRASE_PULAR='AUTORIZO-PULAR-CAIXA:'
FX_FRASE_CONFIRMAR='CONFIRMO-CAIXA:'
FX_FRASE_LIBERAR='AUTORIZO-FLUXO:'
FX_FRASES=("$FX_FRASE_PULAR" "$FX_FRASE_CONFIRMAR" "$FX_FRASE_LIBERAR")
FX_FORA="fora do fluxo"
FX_LINHA="Fluxograma -- "
FX_BARRA=2
FX_SEM_SESSAO="sem-sessao"
FX_CAMPOS_OBRIGATORIOS="acao mensagem-da-pessoa ultima-resposta"
FX_PALAVRAS_RESERVADAS=" if then else elif fi for while until do done case esac select function { } ! [[ ]] time coproc "
FX_PASTAS_VOCABULARIO="acoes verificacoes"
declare -A FX_PREFIXO=([acoes]=fx_acao_ [verificacoes]=fx_verificacao_)

# --- Vocabulário -------------------------------------------------------

fx_funcao() { printf '%s' "${1//-/_}"; }

# Nomes das unidades de uma pasta do vocabulário.
fx_unidades() {
  local f
  for f in "$FX_DIR/$1"/*.sh; do
    [[ -f "$f" ]] && basename "$f" .sh
  done
}

fx_carregar_vocabulario() {
  local pasta nome
  for pasta in $FX_PASTAS_VOCABULARIO; do
    while IFS= read -r nome; do source "$FX_DIR/$pasta/$nome.sh"; done < <(fx_unidades "$pasta")
  done
}

# 0 = existe a unidade $2 na pasta $1.
fx_unidade_existe() { declare -F "${FX_PREFIXO[$1]}$(fx_funcao "$2")" >/dev/null; }

# 0 = a unidade $2 da pasta $1 não leva alvo (FX_ACAO_SEM_ALVO_<nome>=sim,
# FX_VERIFICACAO_SEM_ALVO_<nome>=sim).
fx_sem_alvo() {
  local marca="${FX_PREFIXO[$1]^^}SEM_ALVO_$(fx_funcao "$2")"
  [[ "${!marca}" == sim ]]
}

# Descrição de um arquivo: as linhas de comentário do topo.
fx_descricao() {
  awk 'NR == 1 && /^#!/ { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$1"
}

# --- Texto -------------------------------------------------------------

fx_aparar() {
  local t="$1"
  t="${t#"${t%%[![:space:]]*}"}"
  printf '%s' "${t%"${t##*[![:space:]]}"}"
}

fx_sem_aspas() {
  local t="$1"
  [[ ${#t} -ge 2 && "${t:0:1}" == '"' && "${t: -1}" == '"' ]] && t="${t:1:${#t}-2}"
  printf '%s' "$t"
}

# Uma linha só, sem tabulação: pra prova, histórico e mensagem.
fx_linha() {
  local t="${1//$'\n'/ }"
  t="${t//$'\t'/ }"
  printf '%s' "${t//$FX_US/ }"
}

# Divide $1 em FX_PARTES, no caractere $2 fora de aspas duplas (as aspas
# ficam no pedaço).
fx_dividir() {
  local s="$1" sep="$2" i c q=false atual=""
  FX_PARTES=()
  for (( i = 0; i < ${#s}; i++ )); do
    c="${s:i:1}"
    if [[ "$c" == '"' ]]; then
      if $q; then q=false; else q=true; fi
      atual+="$c"
    elif ! $q && [[ "$c" == "$sep" ]]; then
      [[ -n "$atual" ]] && FX_PARTES+=("$atual")
      atual=""
    else
      atual+="$c"
    fi
  done
  [[ -n "$atual" ]] && FX_PARTES+=("$atual")
  return 0
}

# Item de lista "nome[:alvo]" -> FX_ITEM_NOME, FX_ITEM_ALVO (sem aspas).
fx_item() {
  FX_ITEM_NOME="${1%%:*}"
  FX_ITEM_ALVO=""
  [[ "$1" == *:* ]] && FX_ITEM_ALVO=$(fx_sem_aspas "${1#*:}")
  return 0
}

# "<nome> <resto>" -> FX_PAR_NOME, FX_PAR_VALOR.
fx_par() {
  local t
  t=$(fx_aparar "$1")
  FX_PAR_NOME="${t%% *}"
  FX_PAR_VALOR=""
  [[ "$t" == *" "* ]] && FX_PAR_VALOR=$(fx_aparar "${t#* }")
  return 0
}

# --- Caminho -----------------------------------------------------------

# Caminho absoluto de $1 (relativo a $2), com "." e ".." resolvidos e a
# parte que existe no disco pelo caminho físico.
fx_absoluto() {
  local p="$1" base="$2" parte existe="" resto=""
  local -a partes saida=()
  [[ "$p" == /* ]] || p="$base/$p"
  IFS='/' read -ra partes <<< "$p"
  for parte in "${partes[@]}"; do
    case "$parte" in
      ''|.) ;;
      ..) [[ ${#saida[@]} -gt 0 ]] && unset 'saida[${#saida[@]}-1]' ;;
      *) saida+=("$parte") ;;
    esac
  done
  p=""
  for parte in "${saida[@]}"; do p+="/$parte"; done
  [[ -z "$p" ]] && p="/"
  existe="$p"
  while [[ "$existe" != "/" && ! -d "$existe" ]]; do
    resto="/${existe##*/}$resto"
    existe="${existe%/*}"
    [[ -z "$existe" ]] && existe="/"
  done
  existe=$(cd -P -- "$existe" 2>/dev/null && pwd) || existe="${p%"$resto"}"
  [[ "$existe" == "/" ]] && existe=""
  printf '%s%s' "$existe" "$resto"
}

# O arquivo real de $1 (relativo a $2), seguindo atalhos.
fx_real() {
  local p alvo n=0
  p=$(fx_absoluto "$1" "$2")
  while [[ -L "$p" ]] && (( n++ < 40 )); do
    alvo=$(readlink -- "$p")
    p=$(fx_absoluto "$alvo" "$(dirname "$p")")
  done
  printf '%s' "$p"
}

# Caminho de $1 como o fluxograma o vê: relativo à raiz da pasta de
# trabalho, ou absoluto fora dela.
fx_caminho() {
  local a
  a=$(fx_absoluto "$1" "$FX_PASTA")
  if [[ "$a" == "$FX_ARVORE" ]]; then printf '.'
  elif [[ "$a" == "$FX_ARVORE"/* ]]; then printf '%s' "${a#"$FX_ARVORE"/}"
  else printf '%s' "$a"; fi
}

fx_caminho_do_arquivo() { fx_caminho "$(fx_entrada arquivo)"; }

# Expressão regular ancorada de um caminho com "*" (um nível), "**"
# (qualquer profundidade) e "?" (um caractere).
fx_glob_regex() {
  local g="$1" r="" i c
  for (( i = 0; i < ${#g}; i++ )); do
    c="${g:i:1}"
    case "$c" in
      '*')
        if [[ "${g:i+1:1}" == '*' ]]; then
          if [[ "${g:i+2:1}" == '/' ]]; then r+='(.*/)?'; (( i += 2 ))
          else r+='.*'; (( i++ )); fi
        else r+='[^/]*'; fi ;;
      '?') r+='[^/]' ;;
      '.'|'^'|'$'|'+'|'('|')'|'{'|'}'|'|'|'['|']'|'\') r+="\\$c" ;;
      *) r+="$c" ;;
    esac
  done
  printf '^%s$' "$r"
}

# 0 = o caminho $2 bate com o padrão $1 (padrão vazio bate com tudo).
fx_caminho_bate() {
  local re
  [[ -z "$1" ]] && return 0
  re=$(fx_glob_regex "$1")
  [[ "$2" =~ $re ]]
}

# 0 = o caminho $2 é $1 ou fica dentro dele.
fx_dentro() { [[ -n "$1" && ( "$2" == "$1" || "$2" == "$1"/* ) ]]; }

# --- Comando -----------------------------------------------------------

_fx_cortar() {
  [[ -n "${_fx_pedaco//[[:space:]]/}" ]] && FX_PEDACOS+=("$_fx_pedaco")
  _fx_pedaco=""
}

# Pedaços do comando $1 (FX_PEDACOS), separados por ; & | e quebra de
# linha fora de aspas; comentário (de "#" no começo de uma palavra até o
# fim da linha) fica de fora, como o shell faz. 1 = o comando tem o que a
# peça não divide com certeza: substituição de comando, subshell,
# here-document, substituição de processo, aspas sem fechar.
fx_pedacos() {
  local s="$1" i c p q="" inicio=true
  local _fx_pedaco=""
  FX_PEDACOS=()
  for (( i = 0; i < ${#s}; i++ )); do
    c="${s:i:1}"; p="${s:i+1:1}"
    if [[ "$q" == "'" ]]; then
      _fx_pedaco+="$c"; [[ "$c" == "'" ]] && q=""; continue
    fi
    if [[ "$c" == '\' ]]; then _fx_pedaco+="$c$p"; (( i++ )); inicio=false; continue; fi
    if [[ "$q" == '"' ]]; then
      [[ "$c" == '`' || ( "$c" == '$' && "$p" == '(' ) ]] && return 1
      _fx_pedaco+="$c"; [[ "$c" == '"' ]] && q=""; continue
    fi
    if [[ "$c" == '#' ]] && $inicio; then
      while (( i + 1 < ${#s} )) && [[ "${s:i+1:1}" != $'\n' ]]; do (( i++ )); done
      continue
    fi
    inicio=false
    case "$c" in
      "'"|'"') q="$c"; _fx_pedaco+="$c" ;;
      '`'|'('|')') return 1 ;;
      '$') [[ "$p" == '(' ]] && return 1; _fx_pedaco+="$c" ;;
      '<') [[ "$p" == '<' || "$p" == '(' ]] && return 1; _fx_pedaco+="$c" ;;
      '>') [[ "$p" == '(' ]] && return 1; _fx_pedaco+="$c" ;;
      '&')
        if [[ "$p" == '>' ]] || { (( i > 0 )) && [[ "${s:i-1:1}" == '>' ]]; }; then _fx_pedaco+="$c"; else _fx_cortar; inicio=true; fi ;;
      ';'|'|'|$'\n') _fx_cortar; inicio=true ;;
      ' '|$'\t') _fx_pedaco+="$c"; inicio=true ;;
      *) _fx_pedaco+="$c" ;;
    esac
  done
  [[ -n "$q" ]] && return 1
  _fx_cortar
  return 0
}

_fx_guardar_palavra() {
  if $_fx_entrada; then _fx_entrada=false
  elif $_fx_saida; then
    [[ "$_fx_palavra" != "/dev/null" ]] && FX_REDIR+=("$_fx_palavra")
    _fx_saida=false
  else
    FX_PALAVRAS+=("$_fx_palavra")
    [[ ${#FX_PALAVRAS[@]} -eq 1 ]] && _fx_programa_expande=$_fx_expande
  fi
  _fx_palavra=""; _fx_tem=false; _fx_expande=false
}

# Palavras de um pedaço (FX_PALAVRAS, sem aspas) e os arquivos que ele
# escreve por redirecionamento (FX_REDIR), como o shell lê: barra
# invertida seguida de quebra de linha junta as linhas; dentro de aspas
# duplas, a barra só escapa $ ` " \ e a quebra de linha. 1 = pedaço que a
# peça não lê com certeza: variável antes do programa, palavra reservada
# do shell, programa escrito com expansão, redirecionamento sem alvo.
fx_palavras() {
  local s="$1" i c p
  local _fx_palavra="" _fx_tem=false _fx_expande=false _fx_programa_expande=false
  local _fx_entrada=false _fx_saida=false q=""
  FX_PALAVRAS=(); FX_REDIR=()
  for (( i = 0; i < ${#s}; i++ )); do
    c="${s:i:1}"; p="${s:i+1:1}"
    if [[ -n "$q" ]]; then
      if [[ "$c" == "$q" ]]; then q=""
      elif [[ "$q" == '"' && "$c" == '\' ]]; then
        case "$p" in
          $'\n') (( i++ )) ;;
          '$'|'`'|'"'|'\') (( i++ )); _fx_palavra+="$p" ;;
          *) _fx_palavra+="$c" ;;
        esac
      else
        [[ "$q" == '"' && "$c" == '$' ]] && _fx_expande=true
        _fx_palavra+="$c"
      fi
      continue
    fi
    case "$c" in
      "'"|'"') q="$c"; _fx_tem=true ;;
      '\')
        (( i++ ))
        [[ "$p" == $'\n' ]] && continue
        _fx_palavra+="$p"; _fx_tem=true ;;
      ' '|$'\t') $_fx_tem && _fx_guardar_palavra ;;
      '>'|'<'|'&')
        if [[ "$c" == '&' && "${s:i+1:1}" != '>' ]]; then _fx_palavra+="$c"; _fx_tem=true; continue; fi
        if $_fx_tem; then
          if [[ "$_fx_palavra" =~ ^[0-9]+$ ]]; then _fx_palavra=""; _fx_tem=false; else _fx_guardar_palavra; fi
        fi
        if [[ "$c" == '&' ]]; then (( i += 1 )); c='>'; fi
        if [[ "${s:i+1:1}" == "$c" ]]; then (( i += 1 )); fi
        if [[ "${s:i+1:1}" == '&' ]]; then
          (( i++ ))
          while [[ "${s:i+1:1}" =~ [0-9-] ]]; do (( i++ )); done
          continue
        fi
        if [[ "$c" == '>' ]]; then _fx_saida=true; else _fx_entrada=true; fi ;;
      '$'|'*'|'?'|'['|'{'|'~') _fx_expande=true; _fx_palavra+="$c"; _fx_tem=true ;;
      *) _fx_palavra+="$c"; _fx_tem=true ;;
    esac
  done
  [[ -n "$q" ]] && return 1
  $_fx_tem && _fx_guardar_palavra
  ( $_fx_saida || $_fx_entrada ) && return 1
  if [[ ${#FX_PALAVRAS[@]} -gt 0 ]]; then
    [[ "${FX_PALAVRAS[0]}" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] && return 1
    [[ "$FX_PALAVRAS_RESERVADAS" == *" ${FX_PALAVRAS[0]} "* ]] && return 1
    $_fx_programa_expande && return 1
  fi
  return 0
}

# 0 = as palavras ($2...) batem com a forma $1: palavra por palavra, "*"
# vale uma palavra, "..." no fim vale qualquer resto.
fx_forma_bate() {
  local -a f w
  local i
  read -ra f <<< "$1"; shift; w=("$@")
  for (( i = 0; i < ${#f[@]}; i++ )); do
    [[ "${f[i]}" == "..." && $i -eq $(( ${#f[@]} - 1 )) ]] && return 0
    (( i < ${#w[@]} )) || return 1
    [[ "${f[i]}" == "*" || "${f[i]}" == "${w[i]}" ]] || return 1
  done
  (( ${#w[@]} == ${#f[@]} ))
}

# Palavras de um elemento de comando (FX_US entre elas, cada uma com as
# quebras de linha dela) -> FX_EL_PALAVRAS.
fx_palavras_do_elemento() { IFS="$FX_US" read -r -d '' -a FX_EL_PALAVRAS < <(printf '%s' "$1") || :; }

# Nome do programa de uma palavra de comando, sem a pasta.
fx_programa() { printf '%s' "${1##*/}"; }

# --- Bloco do arquivo de regras ----------------------------------------

# Lê o bloco da peça. 1 = configuração que falta ou está errada (FX_ERRO).
fx_configurar() {
  local linha tipo nome principal comum
  local -a nomes
  FX_ERRO=""
  FX_REGRAS="${FLUXOGRAMA_REGRAS:-$1}"
  if [[ -z "$FX_REGRAS" ]]; then
    FX_ERRO="a variável FLUXOGRAMA_REGRAS, com o arquivo de regras do fluxograma, não foi posta na chamada"
    return 1
  fi
  FX_REGRAS=$(fx_real "$FX_REGRAS" "$PWD")
  if [[ ! -f "$FX_REGRAS" ]]; then
    FX_ERRO="o arquivo de regras do fluxograma ($FX_REGRAS) não existe"
    return 1
  fi
  declare -gA FX_CAMPO=() FX_TIPO_DE=() FX_SAIDA=()
  FX_IDS=(); FX_FAZ=(); FX_CUMPRIDA=(); FX_PERGUNTA=(); FX_DEPOIS=(); FX_ESTADO_REL=""
  while IFS= read -r linha; do
    linha=$(fx_aparar "${linha%$'\r'}")
    case "$linha" in
      estado:*) FX_ESTADO_REL=$(fx_aparar "${linha#estado:}") ;;
      campo:*) fx_par "${linha#campo:}"; FX_CAMPO["$FX_PAR_NOME"]="$FX_PAR_VALOR" ;;
      saida:*) fx_par "${linha#saida:}"; FX_SAIDA["$FX_PAR_NOME"]="$FX_PAR_VALOR" ;;
      acao:*)
        read -ra nomes <<< "${linha#acao:}"
        tipo="${nomes[0]}"
        for nome in "${nomes[@]:1}"; do FX_TIPO_DE["$nome"]="$tipo"; done ;;
      caixa:*) fx_ler_caixa "$(fx_aparar "${linha#caixa:}")" || return 1 ;;
    esac
  done < <(awk -v i="$FX_BLOCO_INICIO" -v f="$FX_BLOCO_FIM" '{ sub(/\r$/, "") } $0 == i { d = 1; next } $0 == f { d = 0 } d' "$FX_REGRAS")
  [[ ${#FX_IDS[@]} -eq 0 ]] && return 0
  if [[ -z "$FX_ESTADO_REL" ]]; then
    FX_ERRO="o bloco do fluxograma em $FX_REGRAS não tem a linha 'estado:'"
    return 1
  fi
  for nome in $FX_CAMPOS_OBRIGATORIOS; do
    [[ -n "${FX_CAMPO[$nome]}" ]] || { FX_ERRO="o bloco do fluxograma em $FX_REGRAS não tem a linha 'campo: $nome'"; return 1; }
  done
  comum=$(git -C "$(dirname "$FX_REGRAS")" rev-parse --git-common-dir 2>/dev/null)
  if [[ -n "$comum" ]]; then
    principal=$(dirname "$(fx_absoluto "$comum" "$(dirname "$FX_REGRAS")")")
  else
    principal=$(dirname "$FX_REGRAS")
  fi
  FX_ESTADO=$(fx_absoluto "$FX_ESTADO_REL" "$principal")
  return 0
}

# Confere que cada item da lista $1 é uma unidade da pasta $2, com alvo só
# se ela leva alvo ($3: o que a unidade é, pra mensagem; $4: a caixa).
fx_conferir_lista() {
  local item
  fx_dividir "$1" ','
  for item in "${FX_PARTES[@]}"; do
    fx_item "$item"
    fx_unidade_existe "$2" "$FX_ITEM_NOME" || { FX_ERRO="caixa '$4': $3 desconhecida '$FX_ITEM_NOME' (ver fluxograma.sh vocabulario)"; return 1; }
    if [[ "$item" == *:* ]] && fx_sem_alvo "$2" "$FX_ITEM_NOME"; then
      FX_ERRO="caixa '$4': $3 '$FX_ITEM_NOME' não leva alvo, e a caixa declara '$item' (ver fluxograma.sh vocabulario)"
      return 1
    fi
  done
  return 0
}

# Uma linha "caixa:" (sem a etiqueta): guarda id, faz, cumprida,
# pergunta e de quais caixas ela depende (depois=, caixas declaradas antes
# dela; sem depois=, a caixa anterior); confere nomes do vocabulário.
fx_ler_caixa() {
  local id campo chave valor item faz="" cumprida="" pergunta="" depois
  depois=$(( ${#FX_IDS[@]} - 1 )); (( depois < 0 )) && depois=""
  fx_dividir "$1" ' '
  local -a campos=("${FX_PARTES[@]}")
  id="${campos[0]}"
  if [[ -z "$id" ]] || fx_indice "$id"; then
    FX_ERRO="caixa sem nome ou com nome repetido no fluxograma ('$id')"
    return 1
  fi
  for campo in "${campos[@]:1}"; do
    chave="${campo%%=*}"; valor="${campo#*=}"
    case "$chave" in
      faz) faz="$valor" ;;
      cumprida) cumprida="$valor" ;;
      pergunta) pergunta=$(fx_sem_aspas "$valor") ;;
      depois)
        depois=""
        fx_dividir "$valor" ','
        for item in "${FX_PARTES[@]}"; do
          fx_indice "$item" || { FX_ERRO="caixa '$id': depois=$item não é uma caixa declarada antes dela"; return 1; }
          depois+="${depois:+ }$FX_INDICE"
        done ;;
      *) FX_ERRO="caixa '$id': campo desconhecido '$chave'"; return 1 ;;
    esac
  done
  if [[ -z "$cumprida" && -z "$pergunta" ]]; then
    FX_ERRO="caixa '$id' sem cumprida= nem pergunta="
    return 1
  fi
  fx_conferir_lista "$faz" acoes ação "$id" || return 1
  fx_conferir_lista "$cumprida" verificacoes verificação "$id" || return 1
  FX_IDS+=("$id"); FX_FAZ+=("$faz"); FX_CUMPRIDA+=("$cumprida"); FX_PERGUNTA+=("$pergunta"); FX_DEPOIS+=("$depois")
  return 0
}

# Índice da caixa de nome $1 em FX_INDICE (1 = não há).
fx_indice() {
  local i
  for i in "${!FX_IDS[@]}"; do [[ "${FX_IDS[i]}" == "$1" ]] && { FX_INDICE=$i; return 0; }; done
  return 1
}

# --- Entrada e saída ---------------------------------------------------

fx_entrada() {
  local e="${FX_CAMPO[$1]}"
  [[ -z "$e" ]] && return 0
  printf '%s' "$FX_ENTRADA" | jq -r "($e) // empty" 2>/dev/null
}

fx_ler_entrada() {
  FX_SESSAO=$(fx_entrada sessao)
  FX_ACAO_NOME=$(fx_entrada acao)
  FX_TIPO=""
  [[ -n "$FX_ACAO_NOME" ]] && FX_TIPO="${FX_TIPO_DE[$FX_ACAO_NOME]}"
  FX_ASSISTENTE=$(fx_entrada assistente)
  FX_COMANDO=$(fx_entrada comando)
  FX_PASTA=$(fx_entrada pasta-atual)
  [[ -z "$FX_PASTA" ]] && FX_PASTA="$PWD"
  FX_PASTA=$(fx_absoluto "$FX_PASTA" "$PWD")
}

# Aviso pra IA, no formato de "saida: <momento>"; sem formato, texto puro.
fx_avisar() {
  local formato="${FX_SAIDA[$1]}"
  [[ -z "$2" ]] && return 0
  if [[ -n "$formato" ]]; then jq -n --arg texto "$2" "$formato"
  else printf '%s\n' "$2"; fi
}

# Motivo de barrar, na saída de erro.
fx_erro() { printf '[fluxograma] %s\n' "$1" >&2; }

# --- Estado ------------------------------------------------------------

fx_agora() {
  local t
  t=$(date +%s%N)
  [[ "$t" == *N ]] && t="$(date +%s)000000000"
  printf '%s' "$t"
}

fx_hora() { date -u +%FT%TZ; }

fx_chave() { printf '%s_%s' "$(printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_' | cut -c1-60)" "$(printf '%s' "$1" | cksum | cut -d' ' -f1)"; }

fx_git() { git -C "$FX_ARVORE" "$@" 2>/dev/null; }

fx_gravar_partida() { printf '%s\n' "$1" > "$FX_BDIR/partida"; FX_PARTIDA="$1"; }

# O lugar da pasta $1: FX_ARVORE (a raiz da pasta de trabalho), FX_HEAD,
# FX_BRANCH, FX_ESTADO_NA_ARVORE (a pasta de estado relativa à raiz, se
# fica dentro dela) e FX_LUGAR ("<raiz><TAB><branch>").
fx_lugar() {
  FX_ARVORE=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)
  [[ -z "$FX_ARVORE" ]] && FX_ARVORE="$1"
  FX_HEAD=$(fx_git rev-parse --verify -q HEAD)
  FX_BRANCH=$(fx_git symbolic-ref --quiet --short HEAD)
  [[ -z "$FX_BRANCH" ]] && FX_BRANCH="sem-branch-${FX_HEAD:0:12}"
  FX_ESTADO_NA_ARVORE=""
  fx_dentro "$FX_ARVORE" "$FX_ESTADO" && FX_ESTADO_NA_ARVORE="${FX_ESTADO#"$FX_ARVORE"/}"
  FX_LUGAR="$FX_ARVORE"$'\t'"$FX_BRANCH"
}

fx_pasta_do_andamento() { printf '%s/branches/%s' "$FX_ESTADO" "$(fx_chave "$1")"; }

# O andamento que a sessão segue: o que ela seguia, se ele existe; senão,
# o da branch do lugar.
fx_andamento_da_sessao() {
  local seguido
  seguido=$(head -n 1 "$FX_SDIR/andamento" 2>/dev/null)
  if [[ -n "$seguido" && -s "$(fx_pasta_do_andamento "$seguido")/caixas" ]]; then printf '%s' "$seguido"
  else printf '%s' "$FX_BRANCH"; fi
}

# Lugar, sessão e andamento (FX_ANDAMENTO, a branch dele; FX_BDIR, o
# estado dele; FX_SADIR, o da sessão nele); começa ou recomeça o
# andamento quando preciso; carrega as caixas. Com $1 = ler, só lê o
# andamento da branch do lugar (1 = o fluxograma ainda não viu a branch).
fx_carregar() {
  fx_lugar "$FX_PASTA"
  FX_SDIR="$FX_ESTADO/sessoes/$(fx_chave "${FX_SESSAO:-$FX_SEM_SESSAO}")"
  FX_SO_LE=false
  if [[ "$1" == ler ]]; then FX_SO_LE=true; FX_ANDAMENTO="$FX_BRANCH"; else FX_ANDAMENTO=$(fx_andamento_da_sessao); fi
  FX_BDIR=$(fx_pasta_do_andamento "$FX_ANDAMENTO")
  FX_SADIR="$FX_SDIR/andamentos/$(fx_chave "$FX_ANDAMENTO")"
  if [[ -s "$FX_BDIR/caixas" ]]; then
    FX_PARTIDA=$(head -n 1 "$FX_BDIR/partida" 2>/dev/null)
    fx_ler_caixas
  elif [[ "$1" == ler ]]; then
    return 1
  fi
  [[ "$1" == ler ]] && return 0
  mkdir -p "$FX_BDIR" "$FX_SADIR"
  printf '%s\n' "$FX_ANDAMENTO" > "$FX_SDIR/andamento"
  if [[ ! -s "$FX_BDIR/caixas" ]]; then
    fx_gravar_partida "$FX_HEAD"
    fx_zerar_caixas
    fx_gravar_retratos
  elif [[ "$FX_IDS_GRAVADOS" != "$(fx_assinatura)" ]]; then
    fx_recomecar "as caixas declaradas mudaram"
  elif [[ "$FX_BRANCH" == "$FX_ANDAMENTO" && -n "$FX_PARTIDA" ]] && ! fx_git merge-base --is-ancestor "$FX_PARTIDA" "${FX_HEAD:-$FX_PARTIDA}"; then
    fx_gravar_partida "$(fx_git merge-base "$FX_PARTIDA" "$FX_HEAD")"
    [[ -z "$FX_PARTIDA" ]] && fx_gravar_partida "$FX_HEAD"
    fx_recomecar "a história da branch foi reescrita"
  fi
  fx_classificar_commits
  return 0
}

# Andamento terminado (todas as caixas resolvidas) que a sessão seguia
# numa pasta de outra branch: a sessão passa a seguir o da branch da pasta.
fx_sair_do_andamento_terminado() {
  [[ "$FX_ANDAMENTO" != "$FX_BRANCH" ]] || return 0
  fx_atuais
  (( ${#FX_ATUAIS[@]} == 0 )) || return 0
  printf '%s\n' "$FX_BRANCH" > "$FX_SDIR/andamento"
  fx_carregar
}

# Assinatura das caixas declaradas (nome e de quais depende), pra saber
# quando outras caixas ou outra ordem foram declaradas.
fx_assinatura() {
  local i out=""
  for i in "${!FX_IDS[@]}"; do out+="${out:+ }${FX_IDS[i]}[${FX_DEPOIS[i]// /,}]"; done
  printf '%s' "$out"
}

fx_zerar_caixas() {
  local i
  for i in "${!FX_IDS[@]}"; do fx_abrir "$i"; done
  fx_salvar_caixas
  : > "$FX_BDIR/desde"; : > "$FX_BDIR/confirmadas"
  fx_marcar_atuais
}

fx_ler_caixas() {
  local id est hora prova i
  for i in "${!FX_IDS[@]}"; do fx_abrir "$i"; done
  FX_IDS_GRAVADOS=$(head -n 1 "$FX_BDIR/caixas")
  while IFS=$'\t' read -r id est hora prova; do
    fx_indice "$id" && { FX_EST[FX_INDICE]="$est"; FX_HORA[FX_INDICE]="$hora"; FX_PROVA[FX_INDICE]="$prova"; }
  done < <(tail -n +2 "$FX_BDIR/caixas")
  return 0
}

fx_salvar_caixas() {
  local i
  {
    fx_assinatura; printf '\n'
    for i in "${!FX_IDS[@]}"; do
      printf '%s\t%s\t%s\t%s\n' "${FX_IDS[i]}" "${FX_EST[i]}" "${FX_HORA[i]}" "${FX_PROVA[i]}"
    done
  } > "$FX_BDIR/caixas"
}

fx_abrir() { FX_EST[$1]=aberta; FX_HORA[$1]=""; FX_PROVA[$1]=""; }

# A caixa $1 fica resolvida: $2 = cumprida|pulada; $3 = a prova.
fx_resolver() {
  FX_EST[$1]="$2"; FX_HORA[$1]=$(fx_hora); FX_PROVA[$1]=$(fx_linha "$3")
  fx_salvar_caixas
  fx_registrar "$2" "${FX_IDS[$1]}" "$3"
  fx_marcar_atuais
}

fx_resolvida() { [[ "${FX_EST[$1]}" != aberta ]]; }

# 0 = a caixa $1 está aberta e cada caixa de que ela depende, resolvida
# (cumprida ou pulada): é uma caixa atual.
fx_disponivel() {
  local p
  [[ "${FX_EST[$1]}" == aberta ]] || return 1
  for p in ${FX_DEPOIS[$1]}; do fx_resolvida "$p" || return 1; done
  return 0
}

fx_alcancada() { fx_resolvida "$1" || fx_disponivel "$1"; }

# Caixas atuais, em FX_ATUAIS (vazio quando todas passaram).
fx_atuais() {
  local i
  FX_ATUAIS=()
  for i in "${!FX_IDS[@]}"; do fx_disponivel "$i" && FX_ATUAIS+=("$i"); done
  return 0
}

# 0 = a caixa $2 depende da caixa $1, direta ou indiretamente.
fx_depende_de() {
  local p
  for p in ${FX_DEPOIS[$2]}; do
    [[ "$p" == "$1" ]] && return 0
    fx_depende_de "$1" "$p" && return 0
  done
  return 1
}

fx_desde() { awk -F'\t' -v id="$1" '$1 == id { print $2 }' "$FX_BDIR/desde" 2>/dev/null; }
fx_confirmada() { grep -qxF -- "$1" "$FX_BDIR/confirmadas" 2>/dev/null; }

# A hora em que cada caixa ficou atual, guardada enquanto ela é atual ou
# resolvida: a que acabou de ficar atual ganha a de agora. A confirmação
# da pessoa só fica guardada enquanto a caixa é atual.
fx_marcar_atuais() {
  local i id agora t novo_desde="" novo_conf=""
  agora=$(fx_agora)
  for i in "${!FX_IDS[@]}"; do
    id="${FX_IDS[i]}"
    t=$(fx_desde "$id")
    if fx_disponivel "$i"; then
      novo_desde+="$id"$'\t'"${t:-$agora}"$'\n'
      fx_confirmada "$id" && novo_conf+="$id"$'\n'
    elif fx_resolvida "$i" && [[ -n "$t" ]]; then
      novo_desde+="$id"$'\t'"$t"$'\n'
    fi
  done
  printf '%s' "$novo_desde" > "$FX_BDIR/desde"
  printf '%s' "$novo_conf" > "$FX_BDIR/confirmadas"
}

fx_registrar() {
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(fx_agora)" "$(fx_hora)" "${FX_SESSAO:-$FX_SEM_SESSAO}" "$1" "$(fx_linha "$2")" "$(fx_linha "$3")" >> "$FX_BDIR/historico"
}

# Reabre cada caixa de $1 (índices) e todas as que dependem dela; $2 = o
# motivo. As reabertas perdem a hora e a confirmação.
fx_reabrir() {
  local i k reabre
  local -a lista
  read -ra lista <<< "$1"
  for i in "${!FX_IDS[@]}"; do
    reabre=false
    for k in "${lista[@]}"; do
      { [[ "$i" == "$k" ]] || fx_depende_de "$k" "$i"; } && { reabre=true; break; }
    done
    $reabre || continue
    if fx_resolvida "$i"; then
      fx_abrir "$i"
      fx_registrar reaberta "${FX_IDS[i]}" "$2"
    fi
    awk -F'\t' -v id="${FX_IDS[i]}" '$1 != id' "$FX_BDIR/desde" > "$FX_BDIR/desde.novo" 2>/dev/null; mv "$FX_BDIR/desde.novo" "$FX_BDIR/desde"
    grep -vxF -- "${FX_IDS[i]}" "$FX_BDIR/confirmadas" > "$FX_BDIR/confirmadas.novo" 2>/dev/null; mv "$FX_BDIR/confirmadas.novo" "$FX_BDIR/confirmadas"
  done
  fx_salvar_caixas
  fx_marcar_atuais
}

fx_recomecar() {
  fx_reabrir "${!FX_IDS[*]}" "$1"
  fx_gravar_retratos
}

# --- Fatos do projeto, pras unidades -----------------------------------

# Filtra (entrada padrão, um caminho por linha) o que fica fora da pasta
# de estado da peça.
fx_fora_do_estado() {
  local f
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    [[ -n "$FX_ESTADO_NA_ARVORE" ]] && fx_dentro "$FX_ESTADO_NA_ARVORE" "$f" && continue
    printf '%s\n' "$f"
  done
}

# Caminhos que o git dá separados por NUL ($1: o subcomando; o resto, as
# opções dele), um por linha, sem aspas nem escape (nome com acento sai
# como é).
fx_git_caminhos() { fx_git "$1" -z "${@:2}" | tr '\0' '\n'; }

fx_faixa() { printf '%s' "${FX_PARTIDA:+$FX_PARTIDA..}HEAD"; }

# Classe de cada commit da faixa (do ponto de partida até o HEAD do
# lugar), em FX_CLASSE_DO_COMMIT, dada na primeira vez que o lugar o vê:
# "de-fora" -- já estava numa referência do remoto e foi feito antes da
# última vez que a peça olhou o lugar: chegou de lá -- ou "trabalho". Na
# primeira vez que a peça olha um lugar, o que já está lá conta como feito
# antes. A classe e a hora em que a peça olhou ficam guardadas por lugar,
# no estado do andamento (só lendo, nada é guardado).
fx_classificar_commits() {
  local base c r classe hora olhou agora leu_remoto=false
  local -A remoto=()
  declare -gA FX_CLASSE_DO_COMMIT=()
  [[ -n "$FX_HEAD" ]] || return 0
  base="$FX_BDIR/lugar-$(fx_chave "$FX_LUGAR")"
  while read -r c classe; do [[ -n "$c" ]] && FX_CLASSE_DO_COMMIT[$c]="$classe"; done < <(cat "$base.commits" 2>/dev/null)
  olhou=$(cat "$base.olhou" 2>/dev/null)
  agora=$(date +%s)
  [[ "$olhou" =~ ^[0-9]+$ ]] || olhou=$(( agora + 1 ))
  $FX_SO_LE || printf '%s\n' "$agora" > "$base.olhou"
  while read -r c hora; do
    [[ -n "$c" && -z "${FX_CLASSE_DO_COMMIT[$c]}" ]] || continue
    if ! $leu_remoto; then
      leu_remoto=true
      while IFS= read -r r; do [[ -n "$r" ]] && remoto[$r]=1; done < <(fx_git rev-list --remotes ${FX_PARTIDA:+"^$FX_PARTIDA"})
    fi
    classe=trabalho
    [[ -n "${remoto[$c]}" ]] && (( hora < olhou )) && classe=de-fora
    FX_CLASSE_DO_COMMIT[$c]="$classe"
    $FX_SO_LE || printf '%s %s\n' "$c" "$classe" >> "$base.commits"
  done < <(fx_git log --format='%H %ct' "$(fx_faixa)")
}

# Commits da faixa da classe $1, um por linha, do mais novo ao mais velho.
fx_commits_da_classe() {
  local c
  fx_classificar_commits
  while IFS= read -r c; do
    [[ -n "$c" && "${FX_CLASSE_DO_COMMIT[$c]}" == "$1" ]] && printf '%s\n' "$c"
  done < <(fx_git rev-list "$(fx_faixa)")
}

# Commits feitos no trabalho desde o ponto de partida (os que chegaram do
# remoto não contam).
fx_commits_do_trabalho() { fx_commits_da_classe trabalho; }

# Versão de base de cada arquivo que um commit de fora mudou, em
# FX_BASE_DE ("<arquivo>" -> commit): a do commit de fora mais novo que
# mexeu nele (numa mesclagem, comparada a cada lado).
fx_bases_de_fora() {
  local tok c="" f
  local -A de_fora=()
  declare -gA FX_BASE_DE=()
  while IFS= read -r c; do [[ -n "$c" ]] && de_fora[$c]=1; done < <(fx_commits_da_classe de-fora)
  (( ${#de_fora[@]} )) || return 0
  while IFS= read -r -d '' tok; do
    if [[ "$tok" == $'\x01'* ]]; then c="${tok#$'\x01'}"; continue; fi
    f="${tok#$'\n'}"
    [[ -n "$f" && -n "${de_fora[$c]}" && -z "${FX_BASE_DE[$f]}" ]] && FX_BASE_DE[$f]="$c"
  done < <(fx_git log --topo-order -m --name-only -z --format='%x01%H' "$(fx_faixa)")
}

# Arquivos que o trabalho mudou (em commit ou não, novos e apagados): os
# diferentes do ponto de partida; o que um commit de fora mudou se compara
# com a versão desse commit.
fx_mudados() {
  local f i
  local -a fs=() existem=() base=() agora=()
  local -A mudado=() conteudo=()
  while IFS= read -r f; do [[ -n "$f" ]] && mudado[$f]=1; done < <(
    if [[ -n "$FX_PARTIDA" ]]; then fx_git_caminhos diff --name-only "$FX_PARTIDA" --
    else fx_git_caminhos ls-files; fi
    fx_git_caminhos ls-files --others --exclude-standard)
  fx_bases_de_fora
  if (( ${#FX_BASE_DE[@]} )); then
    fs=("${!FX_BASE_DE[@]}")
    mapfile -t base < <(for f in "${fs[@]}"; do printf '%s:%s\n' "${FX_BASE_DE[$f]}" "$f"; done | fx_git cat-file --batch-check='%(objectname)')
    for f in "${fs[@]}"; do [[ -f "$FX_ARVORE/$f" ]] && existem+=("$f"); done
    if (( ${#existem[@]} )); then
      mapfile -t agora < <(printf '%s\n' "${existem[@]}" | fx_git hash-object --stdin-paths)
      for i in "${!existem[@]}"; do conteudo[${existem[i]}]="${agora[i]}"; done
    fi
    for i in "${!fs[@]}"; do
      f="${fs[i]}"
      [[ "${base[i]}" =~ ^[0-9a-f]+$ ]] || base[i]=""
      if [[ "${conteudo[$f]}" == "${base[i]}" ]]; then unset 'mudado[$f]'; else mudado[$f]=1; fi
    done
  fi
  (( ${#mudado[@]} )) && printf '%s\n' "${!mudado[@]}" | sort | fx_fora_do_estado
  return 0
}

# Arquivos da pasta de trabalho (no controle de versão ou novos, fora dos
# ignorados pelo git).
fx_arquivos() { fx_git_caminhos ls-files -co --exclude-standard | sort -u | fx_fora_do_estado; }

# Arquivos lidos por inteiro nesta sessão, depois do último resumo da
# conversa.
fx_lidos() { cat "$FX_SDIR/lidos" 2>/dev/null; }
fx_guardar_leitura() { printf '%s\n' "$1" >> "$FX_SDIR/lidos"; }
fx_esquecer_leituras() { : > "$FX_SDIR/lidos"; }

# Guarda um comando rodado ($1 = o comando, $2 = o código de saída).
fx_guardar_comando() { printf '%s\t%s\t%s\n' "$(fx_agora)" "$2" "$(printf '%s' "$1" | base64 | tr -d '\n')" >> "$FX_BDIR/comandos"; }

# Comandos rodados pela ação de terminal, do mais velho ao mais novo:
# "<hora ns><TAB><código de saída><TAB><comando>", cada um terminado em
# NUL (o comando como rodou, com as quebras de linha dele).
fx_comandos() {
  local ts cod b64
  while IFS=$'\t' read -r ts cod b64; do
    printf '%s\t%s\t%s\0' "$ts" "$cod" "$(printf '%s' "$b64" | base64 -d 2>/dev/null)"
  done < <(cat "$FX_BDIR/comandos" 2>/dev/null)
}

fx_sim() { printf 'sim\t%s' "$1"; }
fx_nao() { printf 'nao\t%s' "$1"; }

# Verificação pelo primeiro caminho da entrada padrão que bate com o alvo
# $1: fx_sim "<$2> <caminho>", ou fx_nao "$3".
fx_primeiro_que_bate() {
  local f
  while IFS= read -r f; do
    [[ -n "$f" ]] && fx_caminho_bate "$1" "$f" && { fx_sim "$2 $f"; return 0; }
  done
  fx_nao "$3"
}

# --- Caixas ------------------------------------------------------------

# Resultado das condições da caixa $1: FX_FALTA (o que falta, vazio se
# nada), FX_PROVA_NOVA, e FX_FALTA_SO_PESSOA (só falta a confirmação).
# Com $2 = depois, só as verificações que continuam conferidas depois de
# a caixa passar (FX_CONFERE_DEPOIS_<nome>=sim).
fx_conferir_caixa() {
  local i="$1" item saida desde fn depois
  FX_FALTA=""; FX_PROVA_NOVA=""; FX_FALTA_SO_PESSOA=false
  desde=$(fx_desde "${FX_IDS[i]}")
  fx_dividir "${FX_CUMPRIDA[i]}" ','
  for item in "${FX_PARTES[@]}"; do
    fx_item "$item"
    fn=$(fx_funcao "$FX_ITEM_NOME")
    depois="FX_CONFERE_DEPOIS_$fn"
    [[ "$2" == depois && "${!depois}" != sim ]] && continue
    saida=$("${FX_PREFIXO[verificacoes]}$fn" "$FX_ITEM_ALVO" "${desde:-0}")
    if [[ "${saida%%$'\t'*}" == sim ]]; then
      FX_PROVA_NOVA+="${FX_PROVA_NOVA:+; }${saida#*$'\t'}"
    else
      FX_FALTA+="${FX_FALTA:+; }${saida#*$'\t'}"
    fi
  done
  [[ "$2" == depois ]] && return 0
  if [[ -n "${FX_PERGUNTA[i]}" ]]; then
    if fx_confirmada "${FX_IDS[i]}"; then
      FX_PROVA_NOVA+="${FX_PROVA_NOVA:+; }confirmada pela pessoa"
    else
      [[ -z "$FX_FALTA" ]] && FX_FALTA_SO_PESSOA=true
      FX_FALTA+="${FX_FALTA:+; }a confirmação da pessoa ($FX_FRASE_CONFIRMAR ${FX_IDS[i]}): ${FX_PERGUNTA[i]}"
    fi
  fi
  return 0
}

# Reabre cada caixa cumprida em que uma verificação conferida depois de
# ela passar deixou de valer; passa as caixas atuais que estão cumpridas,
# e as que ficam atuais depois delas, até nenhuma passar.
fx_avancar() {
  local i passou=true
  for i in "${!FX_IDS[@]}"; do
    [[ "${FX_EST[i]}" == cumprida ]] || continue
    fx_conferir_caixa "$i" depois
    [[ -n "$FX_FALTA" ]] && fx_reabrir "$i" "deixou de valer: $FX_FALTA"
  done
  while $passou; do
    passou=false
    fx_atuais
    for i in "${FX_ATUAIS[@]}"; do
      fx_conferir_caixa "$i"
      [[ -n "$FX_FALTA" ]] && continue
      fx_resolver "$i" cumprida "$FX_PROVA_NOVA"
      passou=true
      break
    done
  done
  return 0
}

# Índices das caixas cuja lista faz= cobre o elemento ($1 tipo, $2 valor).
fx_donos() {
  local i item fn elementos
  for i in "${!FX_IDS[@]}"; do
    fx_dividir "${FX_FAZ[i]}" ','
    for item in "${FX_PARTES[@]}"; do
      fx_item "$item"
      fn=$(fx_funcao "$FX_ITEM_NOME")
      elementos="FX_ELEMENTOS_$fn"
      [[ " ${!elementos} " == *" $1 "* ]] || continue
      "${FX_PREFIXO[acoes]}$fn" "$FX_ITEM_ALVO" "$1" "$2" && { echo "$i"; break; }
    done
  done
}

# 0 = o elemento escreve no arquivo de regras ou na pasta de estado.
fx_protegido() {
  local abs
  [[ "$1" == escrever ]] || return 1
  abs=$(fx_absoluto "$2" "$FX_ARVORE")
  [[ "$abs" == "$FX_REGRAS" ]] || fx_dentro "$FX_ESTADO" "$abs"
}

# Classe do elemento ($1 tipo, $2 valor): FX_CLASSE = protegido (arquivo
# de regras ou pasta de estado), ok (caixa já alcançada o declara;
# FX_DONOS_OK = essas caixas), adiante (só caixa ainda não alcançada;
# FX_DONO = a primeira) ou fora.
fx_classificar() {
  local i
  FX_CLASSE=fora; FX_DONO=""; FX_DONOS_OK=()
  if fx_protegido "$1" "$2"; then FX_CLASSE=protegido; return 0; fi
  while IFS= read -r i; do
    [[ -z "$i" ]] && continue
    if fx_alcancada "$i"; then FX_CLASSE=ok; FX_DONOS_OK+=("$i")
    elif [[ "$FX_CLASSE" == fora ]]; then FX_CLASSE=adiante; FX_DONO=$i; fi
  done < <(fx_donos "$1" "$2")
  return 0
}

# Caixas a reabrir por uma mudança de classe ok (FX_DONOS_OK): nenhuma,
# se uma delas é atual; senão, as mais adiantadas delas -- as que nenhuma
# outra da lista depende.
fx_a_reabrir() {
  local o o2 mais
  for o in "${FX_DONOS_OK[@]}"; do fx_disponivel "$o" && return 0; done
  for o in "${FX_DONOS_OK[@]}"; do
    mais=true
    for o2 in "${FX_DONOS_OK[@]}"; do
      [[ "$o2" != "$o" ]] && fx_depende_de "$o" "$o2" && { mais=false; break; }
    done
    $mais && printf '%s\n' "$o"
  done
}

# Ação cujo efeito é do tipo $1 (FX_EFEITO_<ação>), em FX_EFEITO_ACAO.
fx_acao_do_efeito() {
  local nome var
  FX_EFEITO_ACAO=""
  while IFS= read -r nome; do
    var="FX_EFEITO_$(fx_funcao "$nome")"
    [[ "${!var}" == "$1" ]] && { FX_EFEITO_ACAO=$(fx_funcao "$nome"); return 0; }
  done < <(fx_unidades acoes)
  return 1
}

# Texto de um elemento, pra pessoa.
fx_elemento_texto() {
  case "$1" in
    comando) printf 'rodar "%s"' "$(fx_linha "$2")" ;;
    ler) printf 'ler %s' "$2" ;;
    procurar) printf 'procurar em %s' "${2:-.}" ;;
    escrever) printf 'escrever %s' "$2" ;;
    acao) printf 'ação %s' "$2" ;;
    nao-reconhecido) printf 'rodar "%s" (comando que a peça não divide com certeza)' "$(fx_linha "$2")" ;;
    *)
      if fx_acao_do_efeito "$1" && declare -F "${FX_PREFIXO[acoes]}${FX_EFEITO_ACAO}_texto" >/dev/null; then
        "${FX_PREFIXO[acoes]}${FX_EFEITO_ACAO}_texto" "$2"
      else printf '%s %s' "$1" "$2"; fi ;;
  esac
}

# Elementos da ação que vai rodar, cada um "<tipo><TAB><valor>" terminado
# em NUL.
fx_elementos() {
  local pedaco alvo
  case "$FX_TIPO" in
    ler) printf 'ler\t%s\0' "$(fx_caminho_do_arquivo)" ;;
    buscar|listar)
      alvo=$(fx_entrada busca-pasta)
      printf 'procurar\t%s\0' "$(fx_caminho "${alvo:-$FX_PASTA}")" ;;
    escrever|editar) printf 'escrever\t%s\0' "$(fx_caminho_do_arquivo)" ;;
    terminal)
      if ! fx_pedacos "$FX_COMANDO"; then printf 'nao-reconhecido\t%s\0' "$(fx_linha "$FX_COMANDO")"; return 0; fi
      for pedaco in "${FX_PEDACOS[@]}"; do
        if ! fx_palavras "$pedaco"; then printf 'nao-reconhecido\t%s\0' "$(fx_linha "$pedaco")"; continue; fi
        [[ ${#FX_PALAVRAS[@]} -gt 0 ]] && printf 'comando\t%s\0' "$(IFS="$FX_US"; printf '%s' "${FX_PALAVRAS[*]}")"
        for alvo in "${FX_REDIR[@]}"; do printf 'escrever\t%s\0' "$(fx_caminho "$alvo")"; done
      done ;;
    *) printf 'acao\t%s\0' "$FX_ACAO_NOME" ;;
  esac
}

# Texto de cada elemento da ação que vai rodar, separados por "; ".
fx_elementos_texto() {
  local tipo valor out=""
  while IFS=$'\t' read -r -d '' tipo valor; do
    [[ -n "$tipo" ]] && out+="${out:+; }$(fx_elemento_texto "$tipo" "$valor")"
  done < <(fx_elementos)
  printf '%s' "$out"
}

# 0 = o comando só roda consultas da própria peça: em cada pedaço, o
# script (pelo arquivo real), ou o interpretador que roda a peça seguido
# do script, e o nome de uma consulta (fx_consulta_<nome>), com no
# máximo um valor a mais.
fx_so_consulta() {
  local pedaco interpretador
  local -a w
  [[ "$FX_TIPO" == terminal ]] || return 1
  fx_pedacos "$FX_COMANDO" || return 1
  interpretador=$(fx_real "$BASH" "/")
  for pedaco in "${FX_PEDACOS[@]}"; do
    fx_palavras "$pedaco" || return 1
    [[ ${#FX_REDIR[@]} -eq 0 ]] || return 1
    w=("${FX_PALAVRAS[@]}")
    if [[ ${#w[@]} -ge 2 && "$(fx_real "${w[0]}" "$FX_PASTA")" != "$FX_SCRIPT" ]] \
      && [[ "$(fx_real "$(command -v -- "${w[0]}" 2>/dev/null || printf '%s' "${w[0]}")" "$FX_PASTA")" == "$interpretador" ]]; then
      w=("${w[@]:1}")
    fi
    [[ ${#w[@]} -ge 2 && ${#w[@]} -le 3 && "$(fx_real "${w[0]}" "$FX_PASTA")" == "$FX_SCRIPT" ]] || return 1
    declare -F "fx_consulta_$(fx_funcao "${w[1]}")" >/dev/null || return 1
  done
  return 0
}

fx_chave_da_acao() { printf '%s|%s|%s' "$FX_ACAO_NOME" "$(fx_entrada arquivo)" "$FX_COMANDO" | cksum | cut -d' ' -f1; }

# 0 = o arquivo de estado da sessão $1 guarda a ação atual.
fx_e_a_acao() {
  local guardada
  guardada=$(cut -f1 "$FX_SDIR/$1" 2>/dev/null)
  [[ -n "$guardada" && "$guardada" == "$(fx_chave_da_acao)" ]]
}

# O que as caixas atuais podem fazer (faz= das caixas já alcançadas).
fx_pode_fazer() {
  local i lista=""
  for i in "${!FX_IDS[@]}"; do
    fx_alcancada "$i" && [[ -n "${FX_FAZ[i]}" ]] && lista+="${lista:+,}${FX_FAZ[i]}"
  done
  printf '%s' "${lista:-nada}"
}

# As caixas atuais, curtas: "<caixa>, <caixa> (<n> de <total>)", com n a
# posição da primeira; vazio quando todas passaram.
fx_posicao_curta() {
  local i ids=""
  fx_atuais
  [[ ${#FX_ATUAIS[@]} -eq 0 ]] && return 0
  for i in "${FX_ATUAIS[@]}"; do ids+="${ids:+, }${FX_IDS[i]}"; done
  printf '%s (%s de %s)' "$ids" "$(( FX_ATUAIS[0] + 1 ))" "${#FX_IDS[@]}"
}

# As caixas atuais, cada uma com o que falta nela: "'<caixa>' (<n> de
# <total>; falta: <...>)", separadas por "; ". Vazio quando todas passaram.
fx_atuais_texto() {
  local i out=""
  fx_atuais
  for i in "${FX_ATUAIS[@]}"; do
    fx_conferir_caixa "$i"
    out+="${out:+; }'${FX_IDS[i]}' ($(( i + 1 )) de ${#FX_IDS[@]}; falta: ${FX_FALTA:-nada})"
  done
  printf '%s' "$out"
}

# Aviso da posição: as caixas atuais, o que falta e o que elas podem fazer.
fx_posicao() {
  local atuais
  atuais=$(fx_atuais_texto)
  if [[ -z "$atuais" ]]; then
    printf 'Fluxograma: todas as caixas passaram. Pode fazer: %s.' "$(fx_pode_fazer)"
  else
    printf 'Fluxograma: caixa atual %s. Pode fazer: %s.' "$atuais" "$(fx_pode_fazer)"
  fi
}

# Avisa a IA da posição no momento $1 ($2 = o que vem antes do aviso) e
# guarda a posição avisada.
fx_avisar_posicao() {
  fx_posicao_curta > "$FX_SDIR/avisada"
  fx_avisar "$1" "$2$(fx_posicao)"
}

# --- Espera e liberação ------------------------------------------------

# A peça espera a pessoa ($1 = o motivo): nenhuma ação passa até a
# próxima mensagem dela. Escreve a frase que diz isso.
fx_esperar_pessoa() {
  printf '%s\n' "$(fx_linha "$1")" > "$FX_SDIR/espera"
  printf 'Nenhuma ação passa até a próxima mensagem da pessoa.'
}

# Barra a ação. $1: pessoa|ia; $2: as caixas do histórico (separadas por
# espaço) ou FX_FORA; $3: o que foi barrado; $4: motivo; $5: nao = a
# pessoa não libera com a frase.
fx_barrar() {
  local caixa motivo="$4"
  if [[ "$5" == nao ]]; then : > "$FX_SDIR/pendente"
  else printf '%s\t%s\n' "$(fx_chave_da_acao)" "$(fx_linha "$3")" > "$FX_SDIR/pendente"; fi
  if [[ "$2" == "$FX_FORA" ]]; then fx_registrar bloqueio "$2" "$3"
  else for caixa in $2; do fx_registrar bloqueio "$caixa" "$3"; done; fi
  [[ "$1" == pessoa ]] && motivo+=" $(fx_esperar_pessoa "$4")"
  fx_erro "$motivo"
  exit "$FX_BARRA"
}

# --- Conferência pelo efeito -------------------------------------------

# 0 = a ação $1 (nome de função) olha o que mudou neste momento ($2 = fim,
# no fim da resposta).
fx_olha_agora() {
  local efeito="FX_EFEITO_$1" no_fim="FX_RETRATO_NO_FIM_$1"
  [[ -n "${!efeito}" ]] || return 1
  [[ "${!no_fim}" != sim || "$2" == fim ]]
}

# Guarda o retrato da ação $1 ($2, o que ela vê) e o lugar dele ($3; sem
# $3, o lugar de agora).
fx_guardar_retrato() {
  printf '%s\n' "$2" | grep -v '^$' > "$FX_BDIR/retrato.$1"
  printf '%s\n' "${3:-$FX_LUGAR}" > "$FX_BDIR/lugar.$1"
}

# Guarda o que cada ação vê agora como a última conferência ($1 = fim
# inclui as que só olham no fim; sem $1, todas). Ação que não consegue
# olhar agora fica com a conferência de antes.
fx_gravar_retratos() {
  local nome fn novo
  while IFS= read -r nome; do
    fn=$(fx_funcao "$nome")
    fx_olha_agora "$fn" "${1:-fim}" || continue
    novo=$("${FX_PREFIXO[acoes]}${fn}_retrato") && fx_guardar_retrato "$nome" "$novo"
  done < <(fx_unidades acoes)
}

# Retrato da ação (função $2) no lugar $1, se a pasta dele ainda existe na
# mesma branch (1 = não existe mais). Roda num subshell.
fx_retrato_no_lugar() {
  fx_lugar "${1%%$'\t'*}"
  [[ "$FX_LUGAR" == "$1" ]] || return 1
  "$2"
}

# Mudanças entre o retrato guardado no arquivo $1 e o de agora ($2): cada
# chave nova, que sumiu ou com outra marca, como elemento do tipo $3.
fx_comparar_retratos() {
  awk -F'\t' -v e="$3" 'FILENAME == ARGV[1] { v[$1] = $2; next } { if (!($1 in v) || v[$1] != $2) print e "\t" $1; delete v[$1] } END { for (k in v) print e "\t" k }' \
    "$1" <(printf '%s\n' "$2" | grep -v '^$') | tr '\n' '\0'
}

# Mudanças desde a última conferência, pelo que cada ação vê, como
# elementos; guarda o que elas veem agora. $1 = fim no fim da resposta. A
# última conferência de um lugar de antes (outra pasta ou outra branch) é
# comparada com ele mesmo, se a pasta dele ainda existe na mesma branch; o
# lugar de agora começa a comparação do zero.
fx_mudancas() {
  local nome fn efeito novo lugar
  while IFS= read -r nome; do
    fn=$(fx_funcao "$nome")
    fx_olha_agora "$fn" "$1" || continue
    efeito="FX_EFEITO_$fn"
    lugar=$(cat "$FX_BDIR/lugar.$nome" 2>/dev/null)
    if [[ "$lugar" != "$FX_LUGAR" ]]; then
      if [[ -f "$FX_BDIR/retrato.$nome" && -n "$lugar" ]] && novo=$(fx_retrato_no_lugar "$lugar" "${FX_PREFIXO[acoes]}${fn}_retrato"); then
        fx_comparar_retratos "$FX_BDIR/retrato.$nome" "$novo" "${!efeito}"
        fx_guardar_retrato "$nome" "$novo" "$lugar"
      fi
      novo=$("${FX_PREFIXO[acoes]}${fn}_retrato") && fx_guardar_retrato "$nome" "$novo"
      continue
    fi
    novo=$("${FX_PREFIXO[acoes]}${fn}_retrato") || continue
    [[ -f "$FX_BDIR/retrato.$nome" ]] && fx_comparar_retratos "$FX_BDIR/retrato.$nome" "$novo" "${!efeito}"
    fx_guardar_retrato "$nome" "$novo"
  done < <(fx_unidades acoes)
}

# Confere as mudanças desde a última conferência: reabre o que voltou
# atrás e barra (pela pessoa) o que nenhuma caixa alcançada permite. 2 =
# barrou.
fx_conferir_efeito() {
  local tipo valor texto="" reabrir="" o liberada=false
  fx_e_a_acao em-uso && liberada=true
  : > "$FX_SDIR/em-uso"
  while IFS=$'\t' read -r -d '' tipo valor; do
    [[ -z "$tipo" ]] && continue
    $liberada && continue
    fx_classificar "$tipo" "$valor"
    case "$FX_CLASSE" in
      ok) while IFS= read -r o; do [[ -n "$o" && " $reabrir " != *" $o "* ]] && reabrir+=" $o"; done < <(fx_a_reabrir) ;;
      protegido) texto+="${texto:+; }$(fx_elemento_texto "$tipo" "$valor") (regra ou estado do fluxograma)" ;;
      *) texto+="${texto:+; }$(fx_elemento_texto "$tipo" "$valor")" ;;
    esac
  done < <(fx_mudancas "$1")
  [[ -n "$reabrir" ]] && fx_reabrir "$reabrir" "mudou o que é de uma caixa já passada"
  if [[ -n "$texto" ]]; then
    fx_registrar bloqueio "$FX_FORA" "$texto"
    fx_erro "mudou o que nenhuma caixa já alcançada permite: $texto. Já aconteceu: só a pessoa decide se desfaz ou mantém. $(fx_esperar_pessoa "mudança fora do fluxo: $texto")"
    return "$FX_BARRA"
  fi
  return 0
}

# --- Linhas da resposta ------------------------------------------------

# Linhas que a resposta precisa trazer: cada caixa que mudou de estado ou
# barrou, e cada ação fora do fluxo barrada, desde a última resposta
# aceita desta sessão.
fx_linhas_da_resposta() {
  local vista caixa evento detalhe
  local -A ultimo_evento=() ja_fora=()
  local -a ordem=() fora=()
  vista=$(cat "$FX_SADIR/vista" 2>/dev/null)
  while IFS=$'\t' read -r evento caixa detalhe; do
    if [[ "$caixa" == "$FX_FORA" ]]; then
      [[ -z "${ja_fora[$detalhe]+x}" ]] && { ja_fora[$detalhe]=1; fora+=("$detalhe"); }
      continue
    fi
    [[ -z "${ultimo_evento[$caixa]+x}" ]] && ordem+=("$caixa")
    ultimo_evento[$caixa]="$evento"
  done < <(awk -F'\t' -v v="${vista:-0}" -v s="${FX_SESSAO:-$FX_SEM_SESSAO}" 'NR > v && $3 == s && ($4 == "cumprida" || $4 == "pulada" || $4 == "reaberta" || $4 == "bloqueio") { print $4 "\t" $5 "\t" $6 }' "$FX_BDIR/historico" 2>/dev/null)
  for caixa in "${ordem[@]}"; do
    fx_indice "$caixa" || continue
    case "${FX_EST[FX_INDICE]}" in
      cumprida) printf '%s%s: cumprida (%s)\n' "$FX_LINHA" "$caixa" "${FX_PROVA[FX_INDICE]}" ;;
      pulada) printf '%s%s: pulada pela pessoa\n' "$FX_LINHA" "$caixa" ;;
      *)
        fx_conferir_caixa "$FX_INDICE"
        if [[ "${ultimo_evento[$caixa]}" == bloqueio ]]; then printf '%s%s: barrou (falta: %s)\n' "$FX_LINHA" "$caixa" "$(fx_linha "$FX_FALTA")"
        else printf '%s%s: reaberta (falta: %s)\n' "$FX_LINHA" "$caixa" "$(fx_linha "$FX_FALTA")"; fi ;;
    esac
  done
  for detalhe in "${fora[@]}"; do printf '%s%s: %s (barrou)\n' "$FX_LINHA" "$FX_FORA" "$detalhe"; done
}

# Número de linhas do arquivo $1 (0 se ele ainda não existe).
fx_contar_linhas() {
  if [[ -f "$1" ]]; then wc -l < "$1" | tr -d ' '; else printf '0'; fi
}

# Linhas que ainda faltam mostrar, com a resposta $1: as que já apareceram
# numa resposta desta vez (mesmo barrada) contam como mostradas. Sem
# nenhuma faltando, a resposta é aceita.
fx_linhas_que_faltam() {
  local linha faltam="" mostradas="$FX_SADIR/mostradas"
  while IFS= read -r linha; do
    [[ -z "$linha" ]] && continue
    [[ "$1" == *"$linha"* ]] && ! grep -qxF -- "$linha" "$mostradas" 2>/dev/null && printf '%s\n' "$linha" >> "$mostradas"
    grep -qxF -- "$linha" "$mostradas" 2>/dev/null || faltam+="$linha"$'\n'
  done < <(fx_linhas_da_resposta)
  if [[ -z "$faltam" ]]; then
    fx_contar_linhas "$FX_BDIR/historico" > "$FX_SADIR/vista"
    : > "$mostradas"
  fi
  printf '%s' "$faltam"
}

# Frases da pessoa na mensagem $1, na ordem em que aparecem. A frase vale
# no começo de uma linha (espaços antes não contam): "<frase><TAB><o texto
# depois dela, na linha>". Frase em outro lugar da linha: "meio<TAB><frase>".
fx_frases_da_mensagem() {
  local linha resto f
  while IFS= read -r linha || [[ -n "$linha" ]]; do
    resto=$(fx_aparar "${linha%$'\r'}")
    for f in "${FX_FRASES[@]}"; do
      if [[ "$resto" == "$f"* ]]; then
        resto="${resto#"$f"}"
        printf '%s\t%s\n' "$f" "$(fx_aparar "$resto")"
        break
      fi
    done
    for f in "${FX_FRASES[@]}"; do
      [[ "$resto" == *"$f"* ]] && printf 'meio\t%s\n' "$f"
    done
  done <<< "$1"
}

# 0 = o motivo tem conteúdo de verdade (não é vazio, reticências nem o
# texto de exemplo "<motivo>").
fx_motivo_real() { [[ "$1" =~ [[:alpha:]] && ! "$1" =~ ^\< && ! "$1" =~ ^\.\. ]]; }
