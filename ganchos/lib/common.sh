#!/bin/bash
# lib/common.sh
#
# Funções compartilhadas por todos os ganchos deste módulo. Todo gancho
# começa com:
#   source "$(dirname "$0")/lib/common.sh"
#   source "$(dirname "$0")/lib/convencao.sh"
#   read_input
#
# Interface do módulo (decisions/0066) -- nenhuma ferramenta de IA é
# conhecida aqui; quem liga uma ferramenta ao módulo é o arquivo do
# projeto que chama os ganchos:
# - CONFORMIDADE_PROJETO: variável de ambiente, posta pelo arquivo do
#   projeto que chama o gancho -- qualquer pasta do projeto (a principal
#   ou uma worktree). O módulo sempre trabalha a partir da pasta
#   principal do repositório (projeto_pela_pasta_principal): regras e
#   estado moram num lugar só, nada é copiado nem ligado em cada
#   worktree.
# - conformidade.declaracoes: chave da configuração do git do projeto,
#   escrita por scripts/instalar.sh -- o arquivo de declaração do
#   projeto (peça 1, lib/convencao.sh).
# - Bloco "chamada" desse arquivo (lib/convencao.sh): onde fica o
#   estado, como ler cada dado da entrada recebida, que nome de ação da
#   ferramenta corresponde a cada tipo de ação do módulo, e como
#   embrulhar cada aviso de saída.
# - Bloqueio: código de saída 2, motivo na saída de erro.
# - CONFORMIDADE_ASSISTENTE: variável de ambiente posta só pelo próprio
#   módulo, quando ele mesmo chama um assistente dele fora da ferramenta
#   (o vigia do git chama assim o juiz) -- quem age é esse assistente
#   (assistente_pela_variavel, seção dos assistentes, mais abaixo).
HOST_PROJECT_DIR="${CONFORMIDADE_PROJETO:-$HOST_PROJECT_DIR}"

# Só estes quatro ficam soltos na raiz de STATE_DIR, de verdade
# compartilhados entre toda sessão passada, presente e futura --
# histórico permanente (overrides, revisão de PR, preview, comando de
# terminal), nunca "estado da sessão atual". Todo o resto (a ficha de
# leituras, a autorização corrente, os diários "nesta sessão") mora
# dentro de SESSIONS_DIR, numa subpasta por sessão (ver
# init_session_state, mais abaixo) -- cada sessão só enxerga a própria
# pasta, nunca lê nem apaga o que outra sessão, rodando ao mesmo tempo
# numa worktree diferente, está escrevendo. Achado ao vivo: antes
# dessa separação, toda sessão (inclusive em worktrees diferentes,
# rodando em paralelo) escrevia no mesmo arquivo único -- uma sessão
# que começava ou compactava podia apagar, por baixo dos pés da outra,
# a prova de que um arquivo tinha acabado de ser lido, fazendo o
# gancho bloquear uma releitura genuína.
#
# Pasta de estado declarada pelo projeto (bloco "chamada", linha
# "estado:"), relativa à raiz -- definida por iniciar_estado, chamada
# por read_input. Sem declaração, não há onde guardar o que a sessão
# leu ou editou: falha fechada.
iniciar_estado() {
  STATE_DIR=$(pasta_de_estado)
  if [[ -z "$STATE_DIR" ]]; then
    block_absoluto "configuração" "o módulo de conformidade não achou a pasta do projeto (variável CONFORMIDADE_PROJETO, posta pelo arquivo do projeto que chama o gancho) ou a pasta de estado (linha 'estado:' do bloco 'chamada' no arquivo de declaração do projeto, achado pela chave conformidade.declaracoes da configuração do git). Ver COMO-USAR.md."
  fi
  ARCHIVE_DIR="${STATE_DIR}/arquivo"
  SESSIONS_DIR="${STATE_DIR}/sessions"
  OVERRIDES_LOG="${STATE_DIR}/overrides.log"
  PREVIEW_LOG="${STATE_DIR}/preview-sessions.log"
  PR_REVIEW_LOG="${STATE_DIR}/pr-review-log.txt"
  mkdir -p "$STATE_DIR" "$ARCHIVE_DIR" "$SESSIONS_DIR"
}

# Caminho completo da pasta de estado declarada; vazio sem a declaração
# ou sem a pasta do projeto. Não bloqueia nem cria pasta: serve a quem só
# consulta (vigias do git, scripts/consulta.sh) e a iniciar_estado, que
# decide o que fazer sem ela. Lê o bloco "chamada" se ainda não foi lido.
pasta_de_estado() {
  local rel
  rel=$(chamada_estado)
  if [[ -z "$rel" ]]; then chamada_carregar; rel=$(chamada_estado); fi
  [[ -n "$HOST_PROJECT_DIR" && -n "$rel" ]] && resolve_path_string "$HOST_PROJECT_DIR" "$rel"
}

# Subpasta das confirmações pontuais dentro da pasta de uma sessão
# (CONFIRM_DIR, init_session_state) -- o mesmo nome pra quem lê de fora
# da sessão (commit_direto_liberado, lib/convencao.sh).
SUBPASTA_CONFIRMACOES="confirmations"

# Limite de idade (segundos) de uma pasta de sessão parada antes da
# varredura mecânica (sweep_stale_sessions) arquivar ela -- rede de
# segurança só pra sessão que travou ou foi fechada à força, sem
# chamar o gancho de fim de sessão (ver fim-da-sessao.sh, que cobre
# o caso normal). Mecânico de propósito: só olha "a pasta está parada
# há mais tempo que isto", nunca julgamento sobre se a sessão "ainda
# importa".
SESSION_STALE_SECONDS=$((3 * 24 * 60 * 60))

# Caminho completo de cada variável "desta sessão" -- recalculado
# sempre que read_input() roda (toda invocação de gancho chama
# read_input logo depois de dar source neste arquivo), porque só
# depois de ler a entrada é que SESSION_ID existe. Nenhuma
# dessas pastas precisa ser "resetada" no início de uma sessão: sessão
# nova tem session_id novo, então a pasta correspondente nasce vazia
# sozinha (mkdir -p); sessão retomada (resume) mantém o mesmo
# session_id de propósito, então continua enxergando a própria
# memória de antes, exatamente como antes desta mudança -- só parou de
# enxergar a de qualquer OUTRA sessão.
init_session_state() {
  [[ -z "$SESSION_ID" ]] && SESSION_ID="sem-id"
  SESSION_STATE_DIR="${SESSIONS_DIR}/${SESSION_ID}"
  AUTH_FILE="${SESSION_STATE_DIR}/current-authorization"
  CONFIRM_DIR="${SESSION_STATE_DIR}/${SUBPASTA_CONFIRMACOES}"
  PENDING_QUESTION_DIR="${SESSION_STATE_DIR}/pending-question"
  SYNTHESIS_FILE="${SESSION_STATE_DIR}/synthesis.json"
  EDIT_LOG="${SESSION_STATE_DIR}/edit-order.log"
  READ_LOG="${SESSION_STATE_DIR}/read-log.txt"
  PARTIAL_READ_LOG="${SESSION_STATE_DIR}/partial-read-log.txt"
  BASH_COMMAND_LOG="${SESSION_STATE_DIR}/bash-command-log.txt"
  ASSISTENTES_DO_MODULO_FILE="${SESSION_STATE_DIR}/assistentes-do-modulo"
  TRAVA_PENDENTE_FILE="${SESSION_STATE_DIR}/trava-pendente"
  BLOQUEIO_SEM_RESPOSTA_FILE="${SESSION_STATE_DIR}/bloqueio-sem-resposta"
  mkdir -p "$CONFIRM_DIR" "$PENDING_QUESTION_DIR"
}

# Move (nunca apaga) a pasta inteira de estado de UMA sessão pro
# arquivo histórico -- mesma filosofia já usada nos diários antigos
# ("o diário nunca é substituído", ver comentário mais abaixo): a
# sessão termina, mas a prova do que ela fez continua disponível pra
# investigar depois, só tirada do caminho das checagens "desta
# sessão". Chamada tanto pelo encerramento normal (fim-da-sessao.sh)
# quanto pela varredura mecânica (sweep_stale_sessions).
archive_session_dir() {
  local id="$1" origem carimbo
  [[ -z "$id" ]] && return 0
  origem="${SESSIONS_DIR}/${id}"
  [[ -d "$origem" ]] || return 0
  carimbo=$(date -u +%Y%m%dT%H%M%SZ)
  mkdir -p "$ARCHIVE_DIR"
  mv "$origem" "${ARCHIVE_DIR}/${carimbo}-sessao-${id}" 2>/dev/null
}

# Varredura mecânica, chamada uma vez por início de sessão
# (inicio-da-sessao.sh): qualquer pasta de sessão (exceto a desta
# sessão atual) parada há mais que SESSION_STALE_SECONDS vai pro
# arquivo. Cobre a sessão que travou, foi fechada à força, ou por
# qualquer outro motivo nunca chamou fim-da-sessao.sh -- sem isso, essa
# pasta ficaria em sessions/ pra sempre, nunca arquivada. Fato puro
# (idade da pasta), nunca checa se o processo da sessão ainda existe.
sweep_stale_sessions() {
  local dir id mtime agora
  [[ -d "$SESSIONS_DIR" ]] || return 0
  agora=$(date -u +%s)
  for dir in "${SESSIONS_DIR}"/*/; do
    [[ -d "$dir" ]] || continue
    id=$(basename "${dir%/}")
    [[ "$id" == "$SESSION_ID" ]] && continue
    mtime=$(stat -c %Y "$dir" 2>/dev/null || stat -f %m "$dir" 2>/dev/null) || continue
    [[ -z "$mtime" ]] && continue
    if [[ $(( agora - mtime )) -gt "$SESSION_STALE_SECONDS" ]]; then
      archive_session_dir "$id"
    fi
  done
}

# --- Síntese (estado atual, não o diário) ---------------------------
#
# Isso existe pra três coisas não ficarem repetidas oito vezes: ler o
# JSON de entrada, checar se há autorização ativa (AUTORIZO-TRAVA),
# e registrar em log sempre que algo relevante acontece.
# Cada log deste projeto (edit-order.log, read-log.txt, etc.) é um
# diário: cresce pra sempre, nunca apaga nada, é a fonte bruta -- ótimo
# pra investigar depois, ruim pra checar rápido (checar "isso já foi
# feito?" reler o diário inteiro toda vez, ficando mais lento conforme
# a sessão cresce). A síntese é o oposto: um arquivo pequeno, JSON, que
# guarda só o estado ATUAL de cada coisa (foi tocado? há quanto tempo,
# em número de ações, não em relógio?) -- suficiente pra responder
# "isso já foi feito, e ainda vale?" sem reler nada.
# "Ainda vale" é a parte importante -- a síntese não é "marcar como
# feito pra sempre": cada entrada carrega o número da ação (não da
# hora do relógio) em que foi confirmada, e cada checagem decide, na
# hora, se essa distância (ação atual menos ação registrada) ainda é
# aceitável pra aquela regra específica -- mesmo princípio já usado
# antes só pra citação de documento (janela das 20 leituras mais
# recentes), generalizado agora pra qualquer fato guardado aqui.
# O diário nunca é substituído -- continua existindo, cresce do mesmo
# jeito, serve de prova bruta pra quem quiser investigar ou fazer uma
# segunda conferência independente, sem confiar na síntese de ninguém.
# A síntese só existe *a mais*, como atalho rápido.
# Nasce vazia sozinha, sem precisar de nenhum reinício explícito: o
# arquivo mora dentro da pasta exclusiva desta sessão (SESSION_STATE_DIR,
# ver init_session_state, início deste arquivo), então uma sessão nova
# (session_id novo) nunca encontra fato de outra sessão -- e uma sessão
# retomada (resume, mesmo session_id) continua vendo a própria síntese
# de antes, de propósito.

synthesis_init() {
  if [[ ! -s "$SYNTHESIS_FILE" ]] || ! jq empty "$SYNTHESIS_FILE" >/dev/null 2>&1; then
    echo '{"acao_atual": 0, "fatos": {}}' > "$SYNTHESIS_FILE"
  fi
}

# Nome de arquivo temporário único por chamada (PID + número aleatório)
# -- nunca o mesmo "${SYNTHESIS_FILE}.tmp" fixo de antes: achado ao
# vivo que duas chamadas concorrentes de synthesis_bump/synthesis_set
# (lote de leituras em paralelo, cada uma disparando seu próprio
# post_read_track.sh) escrevendo no mesmo nome fixo truncava o arquivo
# real pra 0 bytes -- e um arquivo vazio, lido por jq (sem -e), produz
# zero valores de saída sem erro nenhum, então toda leitura seguinte
# regravava por cima do mesmo vazio, pra sempre, sem nenhum aviso.
synthesis_tmp_path() {
  echo "${SYNTHESIS_FILE}.$$.${RANDOM}.tmp"
}

# Trava baseada em mkdir (criar uma pasta é atômico entre processos,
# inclusive no Windows -- dois processos tentando criar a mesma pasta
# ao mesmo tempo, só um consegue) -- em volta de cada leitura+escrita
# da ficha. Achado ao vivo: mesmo com o nome de arquivo temporário já
# corrigido (ver synthesis_tmp_path), um lote de escritas concorrentes
# ainda perdia fatos -- cada processo lê o estado atual, escreve o
# próprio resultado por cima, e quem termina por último apaga o que os
# outros escreveram nesse meio-tempo. A trava serializa as escritas:
# só um processo por vez lê e escreve, nenhum fato desaparece. Trava
# "presa" (processo morreu sem liberar) se quebra sozinha depois de
# ~5 segundos de espera, em vez de travar a sessão inteira pra sempre.
synthesis_lock() {
  local lockdir="${SYNTHESIS_FILE}.lock"
  local tentativas=0
  while ! mkdir "$lockdir" 2>/dev/null; do
    tentativas=$((tentativas + 1))
    if [[ $tentativas -gt 50 ]]; then
      rmdir "$lockdir" 2>/dev/null
      break
    fi
    sleep 0.1
  done
}

synthesis_unlock() {
  rmdir "${SYNTHESIS_FILE}.lock" 2>/dev/null
}

# Anda o "relógio" da síntese uma ação -- chamado pelos ganchos
# post_*_track.sh, sempre que algo relevante acontece (leitura
# completa, edição). Devolve o novo valor por stdout.
synthesis_bump() {
  synthesis_lock
  synthesis_init
  local novo tmp
  novo=$(jq '.acao_atual += 1 | .acao_atual' "$SYNTHESIS_FILE" 2>/dev/null)
  [[ -z "$novo" ]] && novo=1
  tmp=$(synthesis_tmp_path)
  if jq --argjson n "$novo" '.acao_atual = $n' "$SYNTHESIS_FILE" > "$tmp" 2>/dev/null && [[ -s "$tmp" ]]; then
    mv "$tmp" "$SYNTHESIS_FILE"
  else
    rm -f "$tmp"
  fi
  synthesis_unlock
  echo "$novo"
}

# Marca um fato como confirmado agora (na ação atual). Uso:
#   synthesis_set "leitura.<nome-do-documento>"
#   synthesis_set "edicao.<modulo>.concept"
synthesis_set() {
  local chave="$1"
  synthesis_lock
  synthesis_init
  local atual tmp
  atual=$(jq -r '.acao_atual' "$SYNTHESIS_FILE" 2>/dev/null)
  tmp=$(synthesis_tmp_path)
  if jq --arg k "$chave" --argjson a "${atual:-0}" '.fatos[$k] = $a' "$SYNTHESIS_FILE" > "$tmp" 2>/dev/null && [[ -s "$tmp" ]]; then
    mv "$tmp" "$SYNTHESIS_FILE"
  else
    rm -f "$tmp"
  fi
  synthesis_unlock
}

# Devolve, por stdout, há quantas ações um fato foi confirmado pela
# última vez (0 = agora mesmo; vazio = nunca confirmado nesta sessão).
synthesis_age() {
  local chave="$1"
  synthesis_init
  local confirmado_em atual
  confirmado_em=$(jq -r --arg k "$chave" '.fatos[$k] // empty' "$SYNTHESIS_FILE" 2>/dev/null)
  [[ -z "$confirmado_em" ]] && return 0
  atual=$(jq -r '.acao_atual' "$SYNTHESIS_FILE" 2>/dev/null)
  echo $(( ${atual:-0} - confirmado_em ))
}

# Um fato foi confirmado, e a distância (em ações) até agora está
# dentro do limite aceitável pra essa regra? Uso:
#   synthesis_fresh "leitura.modulos/README.md" 20
synthesis_fresh() {
  local chave="$1" limite="$2"
  local idade
  idade=$(synthesis_age "$chave")
  [[ -z "$idade" ]] && return 1
  [[ "$idade" -le "$limite" ]]
}

# Igual a synthesis_fresh, mas pra quando o "documento anterior" da
# cascata não tem nome de arquivo fixo (ex.: schemas/, que pode ter
# qualquer nome de arquivo dentro, ou nem existir pra um módulo sem
# contrato de dado). Devolve sucesso se existir ao menos um fato
# "leitura.<algo que começa com o prefixo>" dentro da janela de
# frescor. Uso:
#   synthesis_any_fresh_with_prefix "leitura.$MODDIR/schemas/" 20
# Achado ao vivo enquanto testava esta função: `jq` neste ambiente
# (Windows/Git Bash) devolve as linhas terminadas em "\r\n", e `read`
# só corta o "\n" -- o "\r" sobrava no fim de $chave, fazendo a
# comparação de chave contra `.fatos[$k]` falhar sempre (chave "igual
# visualmente" mas literalmente diferente, por causa do caractere
# invisível). Cortar "\r" explicitamente depois do `read` evita isso.
synthesis_any_fresh_with_prefix() {
  local prefixo="$1" limite="$2"
  synthesis_init
  local atual chave idade
  atual=$(jq -r '.acao_atual' "$SYNTHESIS_FILE" 2>/dev/null)
  while IFS= read -r chave; do
    chave="${chave%$'\r'}"
    [[ -z "$chave" ]] && continue
    idade=$(jq -r --arg k "$chave" '.fatos[$k] // empty' "$SYNTHESIS_FILE" 2>/dev/null)
    [[ -z "$idade" ]] && continue
    if [[ $(( ${atual:-0} - idade )) -le "$limite" ]]; then
      return 0
    fi
  done < <(jq -r --arg p "$prefixo" '.fatos | keys[] | select(startswith($p))' "$SYNTHESIS_FILE" 2>/dev/null)
  return 1
}

# Todo gancho deste módulo lê a entrada via jq (função entrada()
# abaixo). Sem jq instalado, "entrada" falha e devolve string vazia --
# em silêncio, porque entrada() redireciona o erro do jq pra /dev/null
# de propósito (evita que uma chave ausente no JSON vire ruído). Sem
# esta checagem, um hook inteiro "roda" sem checar nada de verdade e
# sem nenhum aviso -- falha travando (fail closed) em vez de falhar
# em silêncio (fail open). Achado ao vivo nesta máquina (jq ausente),
# confirmado por teste real.
require_jq() {
  if ! command -v jq >/dev/null 2>&1; then
    block_absoluto "jq ausente" "jq não está instalado -- todo gancho deste módulo depende dele pra ler a entrada, e sem ele as checagens não travam nada de verdade (silêncio, não segurança). Instale jq (ver COMO-USAR.md, seção Pré-requisito) antes de continuar."
  fi
}

# Lê todo o stdin uma vez (só dá pra ler uma vez por processo) e
# guarda em $HOOK_INPUT pro resto do script usar. Carrega antes o bloco
# "chamada" do projeto (lib/convencao.sh) -- é ele que diz como ler cada
# dado dessa entrada.
read_input() {
  require_jq
  HOOK_INPUT=$(cat)
  projeto_pela_pasta_principal
  chamada_carregar
  iniciar_estado
  SESSION_ID=$(entrada sessao)
  ACAO_NOME=$(entrada acao)
  ACAO=$(chamada_tipo_da_acao "$ACAO_NOME")
  ARVORE_ATUAL=$(git -C "$(entrada pasta-atual)" rev-parse --show-toplevel 2>/dev/null)
  [[ -z "$ARVORE_ATUAL" ]] && ARVORE_ATUAL="$HOST_PROJECT_DIR"
  init_session_state
}

# A pasta do projeto recebida pode ser uma worktree; o módulo usa sempre
# a pasta principal do repositório (a mesma pra toda worktree), de onde
# lê o arquivo de declaração e onde guarda o estado.
projeto_pela_pasta_principal() {
  local raiz
  [[ -z "$HOST_PROJECT_DIR" ]] && return 0
  raiz=$(raiz_do_projeto_pelo_git "$HOST_PROJECT_DIR")
  [[ -n "$raiz" ]] && HOST_PROJECT_DIR="$raiz"
}

# O mesmo arquivo, na árvore onde a sessão trabalha (ARVORE_ATUAL, a
# worktree da pasta atual): a lista de leitura obrigatória é declarada
# uma vez, com caminhos da pasta principal, e vale em qualquer worktree.
na_arvore_atual() {
  local p raiz arv
  p=$(normalize_path "$1")
  raiz=$(normalize_path "$HOST_PROJECT_DIR")
  arv=$(normalize_path "${ARVORE_ATUAL:-$HOST_PROJECT_DIR}")
  if [[ -n "$raiz" && "${p,,}" == "${raiz,,}/"* ]]; then
    echo "${arv}${p:${#raiz}}"
  else
    echo "$p"
  fi
}

# Um dado da entrada, pelo nome genérico do módulo -- a expressão que
# acha esse dado na entrada recebida é sempre a declarada pelo projeto
# (linha "campo:" do bloco "chamada"); nenhum formato de entrada é
# conhecido aqui. Campo não declarado: vazio. Nomes usados pelo módulo:
# sessao, acao, assistente (preenchido só quando a chamada vem de um
# assistente, nunca da sessão principal -- decisions/0067),
# assistente-nome (nome do assistente do módulo que age),
# assistente-chamado (assistente que a ação chama -- decisions/0072),
# pasta-atual,
# registro-da-conversa, comando, arquivo, conteudo-novo, trecho-antigo,
# trecho-novo, leitura-inicio, leitura-limite, busca-pasta,
# busca-padrao, codigo-de-saida, ultima-resposta, mensagem-da-pessoa,
# nome-da-pasta-de-tarefa, pasta-de-tarefa-pedida,
# caminho-da-pasta-de-tarefa, pasta-de-tarefa-atual, pr-numero,
# pr-estado.
entrada() {
  local expr="${CHAMADA_CAMPO[$1]}"
  [[ -z "$expr" ]] && return 0
  printf '%s' "$HOOK_INPUT" | jq -r "(${expr}) // empty" 2>/dev/null
}

# Aviso pra IA, embrulhado no formato que o projeto declarou pra este
# momento (linha "saida: <momento>" do bloco "chamada"; $texto é o
# aviso). Sem formato declarado, sai o texto puro.
saida_aviso() {
  local momento="$1" texto="$2" formato
  [[ -z "$texto" ]] && return 0
  formato="${CHAMADA_SAIDA[$momento]}"
  if [[ -n "$formato" ]]; then
    jq -n --arg texto "$texto" "$formato"
  else
    printf '%s\n' "$texto"
  fi
}

# Pedir confirmação à pessoa antes da ação (padrão acao=perguntar) --
# só no formato que o projeto declarou ("saida: perguntar"). Sem esse
# formato, não há como perguntar: bloqueia com o mesmo motivo.
saida_perguntar() {
  local motivo="$1" rotulo="${2:-confirmação}"
  if [[ -n "${CHAMADA_SAIDA[perguntar]}" ]]; then
    jq -n --arg texto "$motivo" "${CHAMADA_SAIDA[perguntar]}"
    exit 0
  fi
  block "$rotulo" "$motivo"
}

# Aprovar a ação (ação da lista "pode:" de um assistente do módulo,
# decisions/0072) -- só no formato que o projeto declarou ("saida:
# permitir"). Sem formato, nada sai: a ferramenta decide como sempre.
saida_permitir() {
  [[ -n "${CHAMADA_SAIDA[permitir]}" ]] || return 0
  jq -n --arg texto "$1" "${CHAMADA_SAIDA[permitir]}"
}

# --- Liberação de trava (AUTORIZO-TRAVA, decisions/0073) -------------
#
# A frase da pessoa libera só a última trava liberável que barrou uma
# ação da sessão principal (trava-pendente), só naquela ação, e é gasta
# quando a ação passa. Cada linha do arquivo de liberação:
# "<trava>\t<ação>\t<motivo>". Assistente nunca é liberado nem deixa
# trava pendente: quem fala com a pessoa é a sessão principal.

# Chave da ação atual: o nome da ação e o que ela toca (arquivo,
# comando), resumidos numa soma de conferência.
alvo_da_acao() {
  printf '%s|%s|%s' "$ACAO_NOME" "$(normalize_path "$(entrada arquivo)")" "$(entrada comando)" | cksum | cut -d' ' -f1
}

# A ação atual em texto curto, pra mostrar à pessoa.
alvo_da_acao_texto() {
  printf '%s %s%s' "$ACAO_NOME" "$(normalize_path "$(entrada arquivo)")" "$(entrada comando)" | tr '\t\n' '  ' | cut -c1-160
}

# Rótulo de trava numa linha só, sem tabulação.
trava_rotulo() { printf '%s' "$1" | tr '\t\n' '  '; }

# 0 = a pessoa liberou a trava $1 pra ação atual.
trava_liberada() {
  local trava alvo
  e_assistente && return 1
  [[ -s "$AUTH_FILE" ]] || return 1
  trava=$(trava_rotulo "$1"); alvo=$(alvo_da_acao)
  awk -F'\t' -v t="$trava" -v a="$alvo" '$1 == t && $2 == a { f = 1 } END { exit !f }' "$AUTH_FILE" || return 1
  log_override "liberação" "$trava -- $(awk -F'\t' -v t="$trava" -v a="$alvo" '$1 == t && $2 == a { m = $3 } END { print m }' "$AUTH_FILE")"
}

# Guarda a trava $1 como a que a próxima frase da pessoa libera.
trava_pendente_registrar() {
  e_assistente && return 0
  [[ -n "$TRAVA_PENDENTE_FILE" ]] || return 0
  printf '%s\t%s\t%s\n' "$(trava_rotulo "$1")" "$(alvo_da_acao)" "$(alvo_da_acao_texto)" > "$TRAVA_PENDENTE_FILE" 2>/dev/null
}

# A ação atual vai rodar: gasta as liberações dela.
liberacoes_gastar() {
  local alvo
  [[ -s "$AUTH_FILE" ]] || return 0
  alvo=$(alvo_da_acao)
  awk -F'\t' -v a="$alvo" '$2 != a' "$AUTH_FILE" > "${AUTH_FILE}.novo" && mv "${AUTH_FILE}.novo" "$AUTH_FILE"
}

# Confirmação pontual, mais estreita que AUTORIZO-TRAVA -- resolve só
# UM ponto de checagem específico, sem liberar o resto do gancho, ao
# contrário de AUTORIZO-TRAVA (bypass geral, checado uma vez no topo
# do script). Escrita por mensagem-da-pessoa.sh quando SUA mensagem
# (nunca a minha) contém a frase exata esperada pra aquele ponto --
# apagada a cada mensagem nova, mesma regra de não ficar "pendurada".
# Um arquivo por ponto, dentro de CONFIRM_DIR -- generalizado a partir
# dos dois arquivos fixos que existiam antes (current-no-finding-
# confirmation, current-no-adr-confirmation), pra um ponto de checagem
# novo não precisar de uma variável e uma função só pra ele.
confirmation_confirmed() {
  local nome="$1"
  [[ -s "${CONFIRM_DIR}/${nome}" ]]
}

no_finding_confirmed() { confirmation_confirmed "no-finding"; }
no_adr_confirmed() { confirmation_confirmed "no-adr"; }

question_already_asked() {
  local nome="$1"
  [[ -s "${PENDING_QUESTION_DIR}/${nome}" ]]
}

mark_question_asked() {
  local nome="$1" motivo="$2"
  echo "$motivo" > "${PENDING_QUESTION_DIR}/${nome}"
}

# Windows usa "\" como separador de caminho; as checagens deste módulo
# comparam substring com "/" (padrão Unix, usado nas declarações do
# projeto). Sem normalizar, uma checagem como '"$CWD" contém
# "/<pasta de tarefas>/"' nunca bate contra um caminho do Windows tipo
# "H:\...\<pasta de tarefas>\...", mesmo estando de verdade dentro da
# worktree -- bloqueando toda edição por engano. Usar em todo caminho
# (pasta atual, arquivo) antes de comparar ou gravar em log.
normalize_path() {
  echo "${1//\\//}"
}

# Compara dois caminhos ignorando maiúscula/minúscula, depois de
# normalizar a barra de cada um. Necessário porque, no Windows, a letra
# de unidade do mesmo diretório pode chegar em caixas diferentes
# dependendo de quem informou o caminho -- a pasta atual que a
# ferramenta de IA manda pro gancho e o caminho que "git worktree list" devolve para essa
# mesma pasta nem sempre usam a mesma caixa, mesmo apontando pro mesmo
# lugar em disco (sistema de arquivo do Windows não diferencia
# maiúscula de minúscula). Comparação de texto, sem consultar o disco
# nem resolver link simbólico.
paths_equal() {
  local a b
  a=$(normalize_path "$1")
  b=$(normalize_path "$2")
  [[ "${a,,}" == "${b,,}" ]]
}

# Mesma normalização de paths_equal (barra + minúscula), em forma de
# chave -- usar sempre que um caminho de arquivo vira chave de
# leitura na síntese (synthesis_set, leitura_registrar, leitura_valida,
# leitura_valida_do_nome_citado).
# Sem isso, duas grafias do mesmo caminho (ex.: letra de unidade do
# Windows em caixas diferentes -- ver paths_equal) geram chaves
# diferentes para o mesmo arquivo, e uma releitura de verdade não é
# reconhecida como válida.
path_key() {
  local n
  n=$(normalize_path "$1")
  echo "${n,,}"
}

# Lista de leitura obrigatória -- lida direto do arquivo de declaração
# do projeto hospedeiro (ver instructions_file_path, lib/convencao.sh),
# nunca escrita à mão aqui dentro. O trecho relevante é extraído por
# instructions_section (lib/convencao.sh) -- sem o arquivo, ou sem o
# bloco dentro dele, a lista vem vazia e este mecanismo não exige
# nada. Formato único dentro do trecho marcado: link markdown
# ("[texto](caminho)"), exigindo sempre uma leitura completa real e
# registrada, mesma regra de validade de leitura de qualquer outro
# arquivo do projeto (ver decisions/0068) -- inclusive os itens que a
# ferramenta de IA carregue sozinha no início da sessão (esse
# carregamento automático não tem forma mecânica confiável de ser
# confirmado por fora, então a exigência é sempre a mesma pra todo
# item da lista).
#
# Dependência entre arquivos: mandatory_reading_section e
# mandatory_reading_doc_paths chamam instructions_section e
# instructions_file_path, definidas em lib/convencao.sh, não neste
# arquivo -- todo script que usar qualquer uma das duas funções
# abaixo precisa dar source nos dois arquivos (lib/common.sh e
# lib/convencao.sh) antes de chamá-las; a resolução do nome da função
# só acontece em tempo de execução, então a ordem entre os dois
# `source` não importa, só a presença dos dois.
mandatory_reading_section() {
  instructions_section "leitura-obrigatoria"
}

# Resolve um caminho relativo (pode conter "..") a partir de uma pasta
# base, só com manipulação de texto -- nunca via "cd"/"pwd"/"realpath",
# que num ambiente Unix dentro do Windows podem devolver um estilo de
# caminho diferente do resto do sistema (ex. "/h/..." em vez de
# "H:/..."), fazendo uma comparação de texto simples nunca bater, mesmo
# apontando pro mesmo lugar em disco.
resolve_path_string() {
  local base caminho combinado parte prefixo=""
  base=$(normalize_path "$1")
  caminho=$(normalize_path "$2")
  [[ -z "$base" || -z "$caminho" ]] && return 0
  # Caminho absoluto estilo Unix (começa com "/", sem letra de
  # unidade) -- a divisão por "/" logo abaixo produz um primeiro campo
  # vazio (antes da primeira barra), descartado pelo case
  # ""|"."; sem guardar esse prefixo à parte, o resultado saía sempre
  # relativo (sem a barra inicial), quebrando toda comparação ou
  # checagem de arquivo feita depois contra um caminho absoluto de
  # verdade. Caminho estilo Windows ("H:/...") não tem esse problema
  # -- a letra de unidade já é um campo não vazio por si só.
  [[ "$base" == /* ]] && prefixo="/"
  combinado="${base}/${caminho}"
  local pilha=() partes=()
  local IFS='/'
  # Divide sem expandir: um caminho com "*" ou "?" (padrão de busca)
  # nunca vira nome de arquivo da pasta atual.
  read -r -a partes <<< "$combinado"
  for parte in "${partes[@]}"; do
    case "$parte" in
      ""|".") continue ;;
      "..") [[ ${#pilha[@]} -gt 0 ]] && unset 'pilha[-1]' ;;
      *) pilha+=("$parte") ;;
    esac
  done
  echo "${prefixo}${pilha[*]}"
}

# Caminho completo de cada arquivo citado como link markdown no trecho
# marcado -- o texto do link é sempre relativo ao próprio arquivo de
# instruções, não ao projeto. Caminho completo, nunca só o nome do
# arquivo: nada impede o projeto hospedeiro de ter dois arquivos com o
# mesmo nome em pastas diferentes, e usar só o nome faria ler um deles
# contar, por engano, como se todos tivessem sido lidos.
mandatory_reading_doc_paths() {
  local arquivo dir_base caminho
  arquivo=$(instructions_file_path)
  [[ -n "$arquivo" ]] || return 0
  dir_base=$(dirname "$(normalize_path "$arquivo")")
  mandatory_reading_section | grep -oE '\]\(<?[^)>]+>?\)' | sed -E 's/^\]\(<?//; s/>?\)$//' | while IFS= read -r caminho; do
    resolve_path_string "$dir_base" "$caminho"
  done
}

# Devolve, por stdout, o primeiro documento de leitura obrigatória
# ainda sem leitura completa válida nesta sessão (decisions/0068).
# Consulta a ficha (síntese), nunca relendo o diário inteiro. Vazio se
# todos foram lidos -- ou se a lista veio vazia.
first_unread_mandatory_doc() {
  local doc alvo
  while IFS= read -r doc; do
    [[ -z "$doc" ]] && continue
    alvo=$(na_arvore_atual "$doc")
    if ! leitura_valida "$alvo" && ! leitura_valida "$doc"; then
      echo "$alvo"
      return 0
    fi
  done < <(mandatory_reading_doc_paths)
}

# Padrão de emoji, compartilhado entre pre_edit_safety.sh e
# pre_commit_hygiene.sh, e função de esquema impuro, também
# compartilhada -- um lugar só, nunca cópia duplicada que possa
# divergir entre os dois arquivos.
#
# Cobertura, por bloco Unicode (faixas de emoji de verdade, conforme
# `emoji-data.txt` do Unicode Consortium): indicadores regionais
# (bandeiras), pictogramas/emoticons/transporte, símbolos diversos e
# dingbats, símbolos diversos e setas, técnico diverso. Deliberadamente
# fora do padrão: o bloco "Arrows" (setas tipográficas simples, ex.
# "→") e "Geometric Shapes" -- usados como pontuação comum na prosa
# deste projeto (ex. "concept.md → architecture.md"); incluir esses
# blocos bloquearia texto legítimo sem nenhum emoji de verdade.
EMOJI_PATTERN='[\x{1F1E6}-\x{1F1FF}\x{1F300}-\x{1FAFF}\x{2300}-\x{23FF}\x{2600}-\x{27BF}\x{2B00}-\x{2BFF}]'

# "grep -P" com \x{...} acima de 0x7F exige locale UTF-8 -- em locale
# "C"/"POSIX" falha em silêncio (nunca acha nada, nunca bloqueia).
has_emoji() {
  LC_ALL=C.UTF-8 grep -qP "$EMOJI_PATTERN"
}

# Esquema de dado embutido (bloco ```yaml/```json cercado) carregando
# campo fora do contrato de dado puro -- parametrizado pelo chamador
# ($1, regex ERE dos nomes de campo proibidos para aquele projeto; ver
# peça 5, superfície "esquema-embutido", em lib/convencao.sh), nunca
# fixo em "description|example". Texto de entrada via stdin, mesma
# convenção de has_emoji.
schema_block_impure() {
  local campos_proibidos="$1"
  awk -v campos="$campos_proibidos" '
    /^```(yaml|json)[[:space:]]*$/ { infence=1; buf=""; next }
    /^```[[:space:]]*$/ {
      if (infence) {
        if ((buf ~ /required/ || buf ~ /properties/) && buf ~ /type/) {
          if (buf ~ campos) { print "HIT"; exit }
        }
      }
      infence=0; next
    }
    infence { buf = buf $0 "\n" }
  ' | grep -q HIT
}

# Linha de lista longa sem link markdown -- forma de texto fixa,
# mecânica, sem parâmetro de projeto (mesma categoria de has_emoji):
# bullet ("^- ") sem "](" e com mais de 200 caracteres. Generalizada
# pra qualquer texto recebido em $1 -- não mais hardcoded a um caminho
# de arquivo específico; ver peça 3 (so-ponteiro=sim) em
# lib/convencao.sh, que decide A QUAL artefato esta checagem se
# aplica.
linha_ponteiro_violada() {
  local texto="$1"
  echo "$texto" | grep -E '^- ' | grep -Ev '\]\(' | awk 'length > 200' | grep -q .
}

log_override() {
  echo "$(date -u +%FT%TZ) [$1] $2" >> "$OVERRIDES_LOG"
}

BLOCK_REMINDER="Para a IA: conte isso pra pessoa, em poucas palavras, e pare -- nunca tente contornar, nunca decida sozinho que é engano. Só a pessoa destrava, escrevendo a frase de autorização na própria mensagem dela -- você nunca escreve essa frase."
LEMBRETE_IA_RESOLVE="Para a IA: resolva você mesma, fazendo o que esta mensagem pede -- nunca chegando ao mesmo resultado por outro caminho; se não der, conte à pessoa, em poucas palavras, e pare."

# Bloqueia a ação atual com uma mensagem explicando o porquê -- $1 é o
# rótulo curto do ponto de checagem (ex.: "releitura"), $2 é a
# explicação completa mostrada pra pessoa decidir; o aviso padrão
# (BLOCK_REMINDER) entra sozinho, sempre, sem quem chama block()
# precisar repetir essa parte.
#
# Quatro formas, pelo que a trava aceita e por quem a resolve
# (decisions/0073, 0074):
#   block                      liberável com AUTORIZO-TRAVA; só a pessoa resolve
#   block_resolvivel           liberável; a IA resolve fazendo o que a mensagem pede
#   block_absoluto             nunca liberável; só a pessoa resolve
#   block_absoluto_resolvivel  nunca liberável; a IA resolve fazendo o que a mensagem pede
# Trava que só a pessoa resolve, antes de uma ação (ou depois de uma
# ação de terminal que já mudou arquivo fora da pasta de tarefa,
# depois-da-acao.sh), deixa a marca de bloqueio sem resposta: nenhuma
# ação passa até a próxima mensagem da pessoa.
block() { bloquear sim pessoa "$1" "$2"; }
block_resolvivel() { bloquear sim ia "$1" "$2"; }
block_absoluto() { bloquear nao pessoa "$1" "$2"; }
block_absoluto_resolvivel() { bloquear nao ia "$1" "$2"; }

# $1: liberável (sim/nao); $2: quem resolve (pessoa/ia); $3: rótulo da
# trava; $4: motivo.
bloquear() {
  local liberavel="$1" quem="$2" rotulo="$3" motivo="$4" lembrete dica
  if [[ "$liberavel" == "sim" ]]; then
    trava_liberada "$rotulo" && return 0
    trava_pendente_registrar "$rotulo"
  fi
  if [[ "$quem" == "ia" ]]; then
    lembrete="$LEMBRETE_IA_RESOLVE"
  else
    lembrete="$BLOCK_REMINDER"
    bloqueio_marcar "$rotulo" && lembrete="$lembrete Nenhuma outra ação passa até a próxima mensagem da pessoa."
  fi
  dica=$(dica_do_modulo)
  echo "[$rotulo] $motivo $lembrete${dica:+ $dica}" >&2
  exit 2
}

# Deixa a marca de bloqueio sem resposta (só onde o gancho põe
# MARCA_BLOQUEIO=sim -- antes de uma ação, e depois de uma ação de
# terminal que mudou arquivo fora da pasta de tarefa --, e nunca por
# assistente do módulo). 0 = marcou.
bloqueio_marcar() {
  [[ "$MARCA_BLOQUEIO" == "sim" && -n "$BLOQUEIO_SEM_RESPOSTA_FILE" ]] || return 1
  [[ -n "$(assistente_do_modulo)" ]] && return 1
  printf '%s\t%s\n' "$(trava_rotulo "$1")" "$(alvo_da_acao_texto)" > "$BLOQUEIO_SEM_RESPOSTA_FILE" 2>/dev/null
}

# Rótulo de trava em texto curto, pra mostrar à pessoa: até o primeiro
# " -- ", com a pasta do projeto tirada dos caminhos.
trava_texto_curto() {
  local t="${1%% -- *}"
  printf '%s' "${t//$(normalize_path "$HOST_PROJECT_DIR")\//}" | cut -c1-160
}

# Quem resolve o bloqueio do padrão $1: "ia" se declarado resolve=ia;
# senão "pessoa".
quem_resolve_padrao() {
  if [[ "$(padrao_campo "$(padrao_linha_por_id "$1")" "resolve")" == "ia" ]]; then echo ia; else echo pessoa; fi
}

# Caminhos deste módulo e do resto da ferramenta interna do projeto --
# lidos direto do bloco "Ferramentas internas de trabalho desta sessao"
# do .gitignore (fonte única, nenhuma lista própria escrita aqui
# dentro). Motivo da isenção: edição aqui nunca depende da leitura
# obrigatória do projeto hospedeiro, porque este módulo tem sua própria
# documentação e seu próprio processo de escrita, independente do que
# ele fiscaliza -- a isenção é só pra este conjunto de caminhos, nunca
# pro resto do projeto hospedeiro.
internal_tooling_paths() {
  local gitignore="${HOST_PROJECT_DIR}/.gitignore"
  [[ -f "$gitignore" ]] || return 0
  awk '
    /^# Ferramentas internas de trabalho desta sessao/ { dentro=1; next }
    dentro && /^$/ { exit }
    dentro && /^\// { sub(/^\//, ""); sub(/\/$/, ""); print }
  ' "$gitignore"
}

# Um caminho de arquivo/pasta é parte da ferramenta interna acima? O
# caminho ($1; relativo, a partir da pasta $2 ou da pasta atual) vale
# pelo lugar que ele indica, com "." e ".." resolvidos, e a lista vale a
# partir da raiz da pasta de trabalho onde ele fica (a principal ou uma
# worktree): "<pasta de trabalho>/<item da lista>" ou dentro dele --
# nunca uma pasta de mesmo nome mais funda, nem um caminho que só passa
# pela pasta interna (ex.: "<interna>/../src").
is_internal_tooling_path() {
  local caminho rel
  caminho=$(caminho_relativo_a_pasta_de_trabalho "$(caminho_absoluto "$1" "${2:-$(normalize_path "$(entrada pasta-atual)")}")")
  [[ -z "$caminho" || "$caminho" == /* || "$caminho" =~ ^[A-Za-z]:/ ]] && return 1
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    case "$caminho" in
      "$rel"|"$rel"/*) return 0 ;;
    esac
  done < <(internal_tooling_paths)
  return 1
}

# Mesma checagem, pra um comando de terminal inteiro: cada pedaço do
# comando (comando_pedacos) só cita caminhos da ferramenta interna --
# toda palavra depois do programa que indica um caminho (tem "/" ou
# existe a partir da pasta $2) fica dentro dela, e ao menos uma palavra
# assim existe. Comentário do shell não conta (pedaco_analisar).
command_touches_internal_tooling() {
  local comando="$1" pasta="${2:-$(normalize_path "$(entrada pasta-atual)")}" pedaco w algum=false
  [[ -z "$comando" || -z "$(internal_tooling_paths)" ]] && return 1
  while IFS= read -r -d '' pedaco; do
    pedaco_analisar "$pedaco"
    pedaco_sem_palavras_reservadas
    [[ ${#PEDACO_PALAVRAS[@]} -eq 0 ]] && continue
    for w in "${PEDACO_PALAVRAS[@]:1}" "${PEDACO_REDIR_ARQUIVOS[@]}"; do
      [[ -z "$w" || "$w" == -* ]] && continue
      [[ "$w" == */* || -e "$(caminho_absoluto "$w" "$pasta")" ]] || continue
      is_internal_tooling_path "$w" "$pasta" || return 1
      algum=true
    done
  done < <(comando_pedacos "$comando")
  $algum
}

# Caminho absoluto $1 relativo à raiz da pasta de trabalho do projeto
# onde ele fica (pasta_de_trabalho_de: a principal ou uma worktree) --
# o caminho que os modelos da declaração usam (peça 2), qualquer que
# seja a pasta atual da sessão. Fora do projeto, o próprio $1.
caminho_relativo_a_pasta_de_trabalho() {
  local abs wt real
  abs=$(normalize_path "$1")
  [[ -z "$abs" ]] && return 0
  wt=$(pasta_de_trabalho_de "$abs")
  if [[ -n "$wt" ]]; then
    if [[ "$abs" == "$wt/"* ]]; then printf '%s' "${abs#"$wt"/}"; return 0; fi
    real=$(caminho_real "$abs")
    [[ "$real" == "$wt/"* ]] && { printf '%s' "${real#"$wt"/}"; return 0; }
    real=$(cd "$wt" 2>/dev/null && pwd -P)
    local ra; ra=$(caminho_real "$abs")
    [[ -n "$real" && "$ra" == "$real/"* ]] && { printf '%s' "${ra#"$real"/}"; return 0; }
  fi
  printf '%s' "$abs"
}

# --- Validade de uma leitura (decisions/0068) ------------------------
#
# Uma leitura completa de um arquivo vale até a conversa ser resumida
# (o resumo automático feito pela ferramenta de IA, o momento em que a IA certamente perde
# o que leu): conversa-resumida.sh apaga todas as leituras
# da sessão nesse momento. Nada aqui lê nem mede a conversa. Que o que
# a IA escreve bate com os documentos de que ele depende não fica a
# cargo da memória dela -- é julgado a cada edição, contra a cadeia do
# fluxo declarada pelo projeto (artefato_cadeia, lib/convencao.sh;
# scripts/cadeia.sh).
synthesis_set_valor() {
  local chave="$1" valor="$2"
  synthesis_lock
  synthesis_init
  local tmp
  tmp=$(synthesis_tmp_path)
  if jq --arg k "$chave" --argjson v "${valor:-0}" '.fatos[$k] = $v' "$SYNTHESIS_FILE" > "$tmp" 2>/dev/null && [[ -s "$tmp" ]]; then
    mv "$tmp" "$SYNTHESIS_FILE"
  else
    rm -f "$tmp"
  fi
  synthesis_unlock
}

synthesis_get_valor() {
  local chave="$1"
  synthesis_init
  jq -r --arg k "$chave" '.fatos[$k] // empty' "$SYNTHESIS_FILE" 2>/dev/null
}

leitura_registrar() { synthesis_set_valor "leitura_valida.$(path_key "$1")" 1; }

leitura_valida() { [[ -n "$(synthesis_get_valor "leitura_valida.$(path_key "$1")")" ]]; }

# Alguma leitura válida do arquivo que o nome citado ($1) indica no
# texto ($2)? Vale o arquivo lido de mesmo nome, ou o arquivo lido cujo
# nome inteiro termina com o citado e aparece escrito no texto -- a
# expressão de citação do projeto pode cortar o nome num espaço ou numa
# letra acentuada.
leitura_valida_do_nome_citado() {
  local citado texto nome
  citado=$(path_key "$1"); texto=$(path_key "$2")
  synthesis_init
  while IFS= read -r nome; do
    nome="${nome##*/}"
    [[ "$nome" == *"$citado" ]] || continue
    [[ "$nome" == "$citado" || "$texto" == *"$nome"* ]] && return 0
  done < <(jq -r '.fatos | keys[] | select(startswith("leitura_valida."))' "$SYNTHESIS_FILE" 2>/dev/null)
  return 1
}

# Apaga toda leitura registrada na sessão (chamada quando a conversa é
# resumida).
leituras_invalidar() {
  synthesis_lock
  synthesis_init
  local tmp
  tmp=$(synthesis_tmp_path)
  if jq '.fatos |= with_entries(select(.key | startswith("leitura") | not))' "$SYNTHESIS_FILE" > "$tmp" 2>/dev/null && [[ -s "$tmp" ]]; then
    mv "$tmp" "$SYNTHESIS_FILE"
  else
    rm -f "$tmp"
  fi
  synthesis_unlock
}

# --- Reescrita de histórico num comando de terminal -----------------
#
# Um comando de terminal pode juntar vários comandos (&&, ||, ;, |,
# parênteses, crase). Só o pedaço que é de fato um comando git conta
# pra decidir se o comando reescreve histórico -- uma opção "-f" de
# outro programa no mesmo comando ("test -f", "rm -f", "tail -f") não
# tem nada a ver com git, e a palavra "rebase" solta num texto de busca
# ("git log --grep=rebase") não é o subcomando rebase. Ver
# decisions/0062.

# Um pedaço por linha, sem espaço no começo, sem linha vazia.
comando_segmentos() {
  printf '%s\n' "$1" | awk '{ gsub(/&&|\|\||[;|()`]/, "\n"); print }' \
    | sed -E 's/^[[:space:]]+//' | grep -v '^$'
}

# Abertura de PR no começo de um pedaço do comando (comando_tem_segmento):
# "gh pr create" e o sinônimo que o próprio gh aceita, "gh pr new".
ABRE_PR_INICIO='gh[[:space:]]+pr[[:space:]]+(create|new)\b'

# 0 = algum pedaço do comando começa com o comando pedido (regex -E,
# ancorada no começo do pedaço, depois de atribuição de variável) --
# "echo 'gh pr create'" não é abrir PR.
comando_tem_segmento() {
  local inicio="$1" seg
  while IFS= read -r seg; do
    seg=$(printf '%s' "$seg" | sed -E 's/^([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*//')
    printf '%s\n' "$seg" | grep -Eq -- "^${inicio}" && return 0
  done < <(comando_segmentos "$2")
  return 1
}

# 0 = algum pedaço git do comando reescreve histórico (comando_reescritas,
# mais abaixo, na seção das conferências do git). $2: pasta onde o
# comando roda.
comando_reescreve_historico() {
  [[ -n "$(comando_reescritas "$1" "${2:-.}")" ]]
}

# --- Assistentes do módulo (decisions/0072) --------------------------
#
# Cada assistente de assistentes/ declara, na lista "pode:" do topo do
# próprio arquivo, tudo o que faz: "ler" e "listar" (só dentro do
# projeto), "rodar <forma do comando>" e "chamar <assistente>". O que
# não está na lista é barrado. Quem age chega pelo dado assistente-nome
# (nome do arquivo em assistentes/, sem .md).

# Caracteres que compõem comandos, redirecionam, expandem ou escapam no
# shell -- nenhum cabe num comando de assistente do módulo.
CARACTERES_DE_SHELL=';&|<>()$`\{}*?[]~!#'

# Nome do assistente do módulo na variável CONFORMIDADE_ASSISTENTE, que
# só o próprio módulo põe, ao chamar um assistente dele fora da
# ferramenta de IA -- o vigia do git chama assim o juiz (peças 12 e 13).
# A ferramenta aberta por esse comando pode rodar os ganchos do projeto,
# e quem age ali é esse assistente, nunca a sessão principal. Vale só
# nome de assistente do módulo (assistente_arquivo); vazio sem a
# variável ou com outro nome.
assistente_pela_variavel() {
  [[ -n "${CONFORMIDADE_ASSISTENTE:-}" ]] || return 1
  assistente_arquivo "$CONFORMIDADE_ASSISTENTE" >/dev/null && printf '%s' "$CONFORMIDADE_ASSISTENTE"
}

# Quem age é um assistente (qualquer um, do módulo ou não)?
e_assistente() {
  [[ -n "$(entrada assistente)" || -n "$(entrada assistente-nome)" || -n "$(assistente_pela_variavel)" ]]
}

# Pasta do módulo, pelo caminho deste arquivo (ganchos/lib/common.sh),
# só com manipulação de texto.
modulo_dir() {
  local d
  d=$(normalize_path "$(dirname "${BASH_SOURCE[0]}")")
  [[ "$d" == /* || "$d" =~ ^[A-Za-z]:/ ]] || d="$(normalize_path "$PWD")/$d"
  resolve_path_string "$d" "../.."
}

# Caminho absoluto, com "~", "." e ".." resolvidos só no texto. $1:
# caminho; $2: pasta de onde um caminho relativo parte.
caminho_absoluto() {
  local p
  p=$(normalize_path "$1")
  [[ -z "$p" ]] && return 0
  [[ "$p" == "~" || "$p" == "~/"* ]] && p="$(normalize_path "$HOME")${p:1}"
  if [[ "$p" == /* ]]; then
    resolve_path_string "/" "$p"
  elif [[ "$p" =~ ^[A-Za-z]:/ ]]; then
    resolve_path_string "${p%%/*}" "${p#*/}"
  else
    resolve_path_string "$2" "$p"
  fi
}

# Lugar real no disco de um caminho -- a própria pasta, se for pasta;
# senão, a pasta onde ele fica (vazio se ela não existe).
caminho_real() {
  local d
  if [[ -d "$1" ]]; then
    (cd "$1" 2>/dev/null && pwd -P)
    return 0
  fi
  d=$(cd "$(dirname "$1")" 2>/dev/null && pwd -P) || return 0
  printf '%s/%s' "$d" "$(basename "$1")"
}

# 0 = $1 é $2 ou fica dentro de $2. Decide o lugar real no disco; só
# quando ele não existe, o texto.
caminho_dentro_de() {
  local c d
  [[ -z "$1" || -z "$2" ]] && return 1
  c=$(caminho_real "$1"); d=$(cd "$2" 2>/dev/null && pwd -P)
  if [[ -z "$c" || -z "$d" ]]; then
    c=$(path_key "$1"); d=$(path_key "$2")
  fi
  [[ "$c" == "$d" || "$c" == "$d/"* ]]
}

# 0 = $1 (caminho absoluto) fica dentro do projeto: em alguma pasta de
# trabalho dele (pasta_de_trabalho_de, logo abaixo) -- a pasta principal
# ou qualquer worktree, inclusive fora da pasta principal.
dentro_do_projeto() {
  [[ -n "$(pasta_de_trabalho_de "$1")" ]]
}

# --- Pastas de trabalho do projeto (peça 10) ---------------------------
#
# Pasta de trabalho do projeto: a pasta principal do repositório ou
# qualquer worktree dele, pela lista do próprio git (git worktree list, a
# partir da pasta principal). Uma worktree pode ficar dentro da pasta
# principal (ou de outra worktree): o caminho é da mais funda que o
# contém.

# Cada pasta de trabalho do projeto, uma por linha, a principal primeiro
# (ordem do git). Fica de fora o repositório sem pasta de trabalho (bare)
# e a worktree cuja pasta não existe mais. Sem resposta do git, só a
# pasta principal -- nunca lista vazia, que faria todo caminho parecer
# fora do projeto. Quem consulta várias vezes no mesmo processo pode
# guardar a lista em PASTAS_DE_TRABALHO_CACHE.
pastas_de_trabalho_do_projeto() {
  local p lista
  if [[ -n "${PASTAS_DE_TRABALHO_CACHE+x}" ]]; then
    [[ -n "$PASTAS_DE_TRABALHO_CACHE" ]] && printf '%s\n' "$PASTAS_DE_TRABALHO_CACHE"
    return 0
  fi
  [[ -z "$HOST_PROJECT_DIR" ]] && return 0
  lista=$(git -C "$HOST_PROJECT_DIR" worktree list --porcelain 2>/dev/null | tr -d '\r' | awk '
    /^worktree / { if (p != "" && !b) print p; p = substr($0, 10); b = 0; next }
    $0 == "bare" { b = 1 }
    END { if (p != "" && !b) print p }
  ')
  [[ -z "$lista" ]] && lista="$HOST_PROJECT_DIR"
  while IFS= read -r p; do
    p=$(normalize_path "$p")
    [[ -n "$p" && -d "$p" ]] && printf '%s\n' "$p"
  done <<< "$lista"
}

# Pasta de trabalho do projeto que contém o caminho absoluto $1 -- a mais
# funda, porque uma worktree pode ficar dentro de outra pasta de
# trabalho. Vazio = fora do projeto.
pasta_de_trabalho_de() {
  local wt melhor=""
  [[ -z "$1" ]] && return 0
  while IFS= read -r wt; do
    [[ -n "$wt" ]] && caminho_dentro_de "$1" "$wt" && [[ ${#wt} -gt ${#melhor} ]] && melhor="$wt"
  done < <(pastas_de_trabalho_do_projeto)
  printf '%s' "$melhor"
}

# 0 = a palavra $1 (relativa a $2, se não for absoluta) é o arquivo $3
# do módulo (ex.: scripts/consulta.sh) -- mesmo texto, ou mesmo lugar
# real no disco.
e_script_do_modulo() {
  local alvo esperado
  alvo=$(caminho_absoluto "$1" "$2")
  esperado="$(modulo_dir)/$3"
  [[ -z "$alvo" ]] && return 1
  paths_equal "$alvo" "$esperado" && return 0
  alvo=$(caminho_real "$alvo"); esperado=$(caminho_real "$esperado")
  [[ -n "$alvo" && "$alvo" == "$esperado" ]]
}

# Palavras de um comando simples, uma por linha, com aspas simples e
# duplas só agrupando. Falha (1) com qualquer caractere de
# CARACTERES_DE_SHELL, quebra de linha ou aspas sem fechar.
comando_palavras() {
  local cmd="$1" c q="" w="" tem=false i
  [[ "$cmd" == *$'\n'* || "$cmd" == *$'\r'* ]] && return 1
  for ((i = 0; i < ${#CARACTERES_DE_SHELL}; i++)); do
    [[ "$cmd" == *"${CARACTERES_DE_SHELL:i:1}"* ]] && return 1
  done
  for ((i = 0; i < ${#cmd}; i++)); do
    c="${cmd:i:1}"
    if [[ -n "$q" ]]; then
      if [[ "$c" == "$q" ]]; then q=""; else w+="$c"; fi
    elif [[ "$c" == "'" || "$c" == '"' ]]; then
      q="$c"; tem=true
    elif [[ "$c" == " " || "$c" == $'\t' ]]; then
      if $tem; then printf '%s\n' "$w"; w=""; tem=false; fi
    else
      w+="$c"; tem=true
    fi
  done
  [[ -n "$q" ]] && return 1
  $tem && printf '%s\n' "$w"
  return 0
}

# 0 = as palavras ($3...) batem com a forma declarada ($1), rodando na
# pasta $2. Na forma: "<modulo>/<caminho>" = esse arquivo do módulo;
# "<valor>" = uma palavra que não começa com "-"; "<resto>" (só no fim)
# = qualquer palavra até o fim, nenhuma inclusive; palavra com "*" ou
# "?" = curinga (ex.: "*/gradlew"); o resto, palavra igual. Sem
# "<resto>", mesma quantidade de palavras.
forma_bate() {
  local forma="$1" pasta="$2" i f p
  shift 2
  local -a fs
  read -r -a fs <<< "$forma"
  [[ ${#fs[@]} -gt 0 ]] || return 1
  if [[ "${fs[-1]}" == "<resto>" ]]; then
    [[ $# -ge $(( ${#fs[@]} - 1 )) && $# -gt 0 ]] || return 1
  else
    [[ ${#fs[@]} -eq $# ]] || return 1
  fi
  for ((i = 0; i < ${#fs[@]}; i++)); do
    f="${fs[i]}"; p="${@:i+1:1}"
    case "$f" in
      "<resto>") return 0 ;;
      "<valor>") [[ -n "$p" && "$p" != -* ]] || return 1 ;;
      "<modulo>/"*) e_script_do_modulo "$p" "$pasta" "${f#<modulo>/}" || return 1 ;;
      *[\*\?]*) [[ "$p" == $f ]] || return 1 ;;
      *) [[ "$p" == "$f" ]] || return 1 ;;
    esac
  done
  return 0
}

# Arquivo do assistente $1 em assistentes/. Falha (1) se $1 não é nome
# de assistente do módulo.
assistente_arquivo() {
  local arq
  [[ "$1" =~ ^[a-z0-9-]+$ ]] || return 1
  arq="$(modulo_dir)/assistentes/$1.md"
  [[ -f "$arq" ]] || return 1
  printf '%s' "$arq"
}

# Nome de cada assistente do módulo, um por linha.
assistentes_nomes() {
  local f
  for f in "$(modulo_dir)"/assistentes/*.md; do
    [[ -f "$f" ]] || continue
    f="${f##*/}"; printf '%s\n' "${f%.md}"
  done
}

# Lista "pode:" do assistente $1, uma entrada por linha. Falha (1) se
# $1 não é assistente do módulo.
assistente_pode() {
  local arq
  arq=$(assistente_arquivo "$1") || return 1
  tr -d '\r' < "$arq" | awk '
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    /^pode:[[:space:]]*$/ { dentro = 1; next }
    dentro && /^  - / { sub(/^  - /, ""); print; next }
    { dentro = 0 }
  '
}

# Arquivos do módulo que algum assistente roda (primeira palavra das
# formas "rodar <modulo>/..."), sem "<modulo>/", um por linha.
scripts_dos_assistentes() {
  local nome entrada
  while IFS= read -r nome; do
    while IFS= read -r entrada; do
      [[ "$entrada" == "rodar <modulo>/"* ]] || continue
      entrada="${entrada#rodar <modulo>/}"
      printf '%s\n' "${entrada%% *}"
    done < <(assistente_pode "$nome")
  done < <(assistentes_nomes) | sort -u
}

# Palavras de um pedaço de comando, uma por linha, sem "bash " na frente
# e sem aspas -- só pra reconhecer qual programa o pedaço roda.
segmento_palavras() {
  local seg="${1#bash }" w
  local -a ws
  seg="${seg//\"/}"; seg="${seg//\'/}"
  read -r -a ws <<< "$seg"
  for w in "${ws[@]}"; do printf '%s\n' "$w"; done
}

# Nome do assistente que o comando atual pede as instruções
# ("<modulo>/scripts/consulta.sh instrucoes <nome>" em algum pedaço);
# vazio se nenhum.
assistente_reivindicado() {
  local seg pasta
  local -a ws
  pasta=$(normalize_path "$(entrada pasta-atual)")
  while IFS= read -r seg; do
    mapfile -t ws < <(segmento_palavras "$seg")
    [[ ${#ws[@]} -ge 3 && "${ws[1]}" == "instrucoes" ]] || continue
    e_script_do_modulo "${ws[0]}" "$pasta" "scripts/consulta.sh" || continue
    assistente_arquivo "${ws[2]}" >/dev/null && { printf '%s' "${ws[2]}"; return 0; }
  done < <(comando_segmentos "$(entrada comando)")
}

# Nome do assistente do módulo que age agora, reconhecido pelo nome ou
# por estar pedindo as próprias instruções neste comando; vazio se quem
# age não é um deles.
assistente_do_modulo_agindo() {
  local nome
  nome=$(assistente_do_modulo)
  [[ -z "$nome" ]] && e_assistente && nome=$(assistente_reivindicado)
  printf '%s' "$nome"
}

# Guarda, pra sessão, que o assistente que age ($(entrada assistente))
# é o assistente do módulo $1. Sem identificador de assistente, nada.
assistente_registrar() {
  local id
  id=$(entrada assistente)
  [[ -z "$id" || -z "$ASSISTENTES_DO_MODULO_FILE" ]] && return 0
  printf '%s %s\n' "$id" "$1" >> "$ASSISTENTES_DO_MODULO_FILE"
}

# Nome do assistente do módulo que age agora: o da variável posta pelo
# módulo (assistente_pela_variavel), o dado assistente-nome, ou o que
# esse assistente registrou ao pedir as próprias instruções
# (assistente_registrar). Vazio se quem age não é um deles.
assistente_do_modulo() {
  local nome id
  nome=$(assistente_pela_variavel)
  [[ -n "$nome" ]] && { printf '%s' "$nome"; return 0; }
  nome=$(entrada assistente-nome)
  if [[ -n "$nome" ]] && assistente_arquivo "$nome" >/dev/null; then
    printf '%s' "$nome"; return 0
  fi
  id=$(entrada assistente)
  [[ -n "$id" && -f "$ASSISTENTES_DO_MODULO_FILE" ]] || return 0
  nome=$(awk -v id="$id" '$1 == id { n = $2 } END { print n }' "$ASSISTENTES_DO_MODULO_FILE")
  [[ -n "$nome" ]] && assistente_arquivo "$nome" >/dev/null && printf '%s' "$nome"
}

# Frase acrescentada a um bloqueio (block()) pra assistente ainda não
# reconhecido como do módulo -- só pra assistente, nunca pra sessão
# principal. Só muda o texto de um bloqueio que já ia acontecer; nunca
# o resultado.
dica_do_modulo() {
  [[ -n "$(assistente_do_modulo)" ]] && return 0
  e_assistente || return 0
  printf 'Se você é assistente do módulo de conformidade e ainda não tem as suas instruções, isto não é contornar a trava: rode %s/scripts/consulta.sh instrucoes <nome> sozinho, sem nada antes nem depois, e siga o que ele mostrar.' "$(modulo_dir)"
}

# 0 = a ação atual está na lista "pode:" do assistente $1.
assistente_permite() {
  local pode pasta alvo base padrao entrada_pode
  local -a palavras
  pode=$(assistente_pode "$1") || return 1
  pasta=$(normalize_path "$(entrada pasta-atual)")
  [[ -z "$pasta" ]] && pasta=$(normalize_path "$HOST_PROJECT_DIR")
  case "$ACAO" in
    livre) return 0 ;;
    ler)
      grep -qx "ler" <<< "$pode" || return 1
      alvo=$(caminho_absoluto "$(entrada arquivo)" "$pasta")
      [[ -n "$alvo" ]] && dentro_do_projeto "$alvo"
      ;;
    listar)
      grep -qx "listar" <<< "$pode" || return 1
      base=$(caminho_absoluto "$(entrada busca-pasta)" "$pasta")
      [[ -z "$base" ]] && base="$pasta"
      dentro_do_projeto "$base" || return 1
      padrao=$(entrada busca-padrao)
      [[ -z "$padrao" ]] && return 0
      dentro_do_projeto "$(caminho_absoluto "$padrao" "$base")"
      ;;
    terminal)
      alvo=$(comando_palavras "$(entrada comando)") || return 1
      mapfile -t palavras <<< "$alvo"
      while IFS= read -r entrada_pode; do
        [[ "$entrada_pode" == "rodar "* ]] || continue
        forma_bate "${entrada_pode#rodar }" "$pasta" "${palavras[@]}" && return 0
      done <<< "$pode"
      return 1
      ;;
    chamar)
      [[ -n "$(entrada assistente-chamado)" ]] && grep -qxF "chamar $(entrada assistente-chamado)" <<< "$pode"
      ;;
    *) return 1 ;;
  esac
}

# --- Pedaços de um comando de terminal (decisions/0074) -------------

# Cada programa que o comando roda, separado por NUL: o que vem entre
# ; & | && || quebra de linha, parênteses, crase e substituição de
# comando -- inclusive dentro de aspas duplas --, com as aspas
# preservadas e sem o corpo de here-document. Separador dentro de aspas,
# ou escapado, não separa.
comando_pedacos() {
  local cmd="$1" n=${#1} i=0 c prox ant q="" seg="" dl linha j depth inner
  local -a fim_heredoc=()
  while (( i < n )); do
    c="${cmd:i:1}"; prox="${cmd:i+1:1}"; ant=""; (( i > 0 )) && ant="${cmd:i-1:1}"
    if [[ "$q" == "'" ]]; then
      seg+="$c"; [[ "$c" == "'" ]] && q=""; ((i++)); continue
    fi
    if [[ "$c" == "\\" ]]; then seg+="$c$prox"; ((i += 2)); continue; fi
    if [[ "$c" == '$' && "$prox" == '(' ]] || [[ "$q" == '"' && "$c" == '`' ]]; then
      if [[ "$c" == '`' ]]; then
        j=$((i + 1)); while (( j < n )) && [[ "${cmd:j:1}" != '`' ]]; do ((j++)); done
        inner="${cmd:i+1:j-i-1}"; i=$((j + 1))
      else
        depth=1; j=$((i + 2))
        while (( j < n && depth > 0 )); do
          [[ "${cmd:j:1}" == '(' ]] && ((depth++))
          [[ "${cmd:j:1}" == ')' ]] && ((depth--))
          ((j++))
        done
        inner="${cmd:i+2:j-i-3}"; i=$j
      fi
      seg+="S"
      comando_pedacos "$inner"
      continue
    fi
    if [[ "$q" == '"' ]]; then
      seg+="$c"; [[ "$c" == '"' ]] && q=""; ((i++)); continue
    fi
    if [[ "$c" == "'" || "$c" == '"' ]]; then q="$c"; seg+="$c"; ((i++)); continue; fi
    if [[ "$c" == '<' && "$prox" == '<' && "${cmd:i+2:1}" != '<' ]]; then
      j=$((i + 2)); [[ "${cmd:j:1}" == '-' ]] && ((j++))
      while [[ "${cmd:j:1}" == ' ' ]]; do ((j++)); done
      dl=""
      while (( j < n )) && [[ ! "${cmd:j:1}" =~ [[:space:]\;\&\|\<\>\(\)] ]]; do dl+="${cmd:j:1}"; ((j++)); done
      seg+="${cmd:i:j-i}"; i=$j
      dl="${dl//\'/}"; dl="${dl//\"/}"; dl="${dl//\\/}"
      [[ -n "$dl" ]] && fim_heredoc+=("$dl")
      continue
    fi
    if [[ "$c" == '&' && ( "$prox" == '>' || "$ant" == '>' ) ]]; then seg+="$c"; ((i++)); continue; fi
    if [[ "$c" == $'\n' || "$c" == ';' || "$c" == '&' || "$c" == '|' || "$c" == '(' || "$c" == ')' || "$c" == '`' ]]; then
      [[ -n "${seg//[[:space:]]/}" ]] && printf '%s\0' "$seg"
      seg=""; ((i++))
      if [[ "$c" == $'\n' && ${#fim_heredoc[@]} -gt 0 ]]; then
        for dl in "${fim_heredoc[@]}"; do
          while (( i < n )); do
            linha="${cmd:i}"; linha="${linha%%$'\n'*}"
            i=$((i + ${#linha} + 1))
            [[ "${linha#"${linha%%[!$'\t']*}"}" == "$dl" ]] && break
          done
        done
        fim_heredoc=()
      fi
      continue
    fi
    seg+="$c"; ((i++))
  done
  [[ -n "${seg//[[:space:]]/}" ]] && printf '%s\0' "$seg"
}

# Guarda uma palavra lida por pedaco_analisar: alvo de redirecionamento,
# palavra pulada (alvo de entrada), atribuição de variável no começo, ou
# palavra do programa.
_pedaco_palavra() {
  if $PEDACO_PULA; then PEDACO_PULA=false
  elif $PEDACO_ALVO; then
    if [[ "$1" != "/dev/null" ]]; then
      [[ -z "$PEDACO_REDIR_ARQUIVO" ]] && PEDACO_REDIR_ARQUIVO="$1"
      PEDACO_REDIR_ARQUIVOS+=("$1")
    fi
    PEDACO_ALVO=false
  elif [[ ${#PEDACO_PALAVRAS[@]} -eq 0 && "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then :
  else PEDACO_PALAVRAS+=("$1"); fi
}

# Palavras de um pedaço (PEDACO_PALAVRAS, sem aspas, sem redirecionamento,
# sem atribuição de variável no começo e sem comentário), o primeiro arquivo que ele
# escreve por redirecionamento (PEDACO_REDIR_ARQUIVO) e todos eles, na
# ordem (PEDACO_REDIR_ARQUIVOS -- o shell cria cada um, não só o
# primeiro); /dev/null e descritor não contam.
pedaco_analisar() {
  local s="$1" n=${#1} i=0 c q="" w="" tem=false
  PEDACO_PALAVRAS=(); PEDACO_REDIR_ARQUIVO=""; PEDACO_REDIR_ARQUIVOS=(); PEDACO_PULA=false; PEDACO_ALVO=false
  while (( i < n )); do
    c="${s:i:1}"
    if [[ -n "$q" ]]; then
      if [[ "$c" == "$q" ]]; then q=""
      elif [[ "$q" == '"' && "$c" == "\\" ]]; then w+="${s:i+1:1}"; ((i++))
      else w+="$c"; fi
      ((i++)); continue
    fi
    if [[ "$c" == "'" || "$c" == '"' ]]; then q="$c"; tem=true; ((i++)); continue; fi
    if [[ "$c" == "\\" ]]; then w+="${s:i+1:1}"; tem=true; ((i += 2)); continue; fi
    if [[ "$c" == '>' || "$c" == '<' || ( "$c" == '&' && "${s:i+1:1}" == '>' ) ]]; then
      # palavra só de dígitos antes do operador é o descritor
      if $tem && [[ ! "$w" =~ ^[0-9]+$ ]]; then _pedaco_palavra "$w"; fi
      w=""; tem=false
      if [[ "$c" == '&' ]]; then ((i++)); c='>'; fi
      [[ "${s:i+1:1}" == "$c" ]] && ((i++))
      [[ "$c" == '<' && "${s:i+1:1}" == '<' ]] && ((i++))
      if [[ "${s:i+1:1}" == '&' ]]; then
        ((i += 2)); while [[ "${s:i:1}" =~ [0-9-] ]]; do ((i++)); done; continue
      fi
      if [[ "$c" == '>' ]]; then PEDACO_ALVO=true; else PEDACO_PULA=true; fi
      ((i++)); continue
    fi
    if [[ "$c" == ' ' || "$c" == $'\t' ]]; then
      $tem && _pedaco_palavra "$w"
      w=""; tem=false; ((i++)); continue
    fi
    # "#" no começo de uma palavra, fora de aspas: comentário do shell
    # até o fim do pedaço -- nada dali em diante roda.
    [[ "$c" == '#' ]] && ! $tem && break
    w+="$c"; tem=true; ((i++))
  done
  $tem && _pedaco_palavra "$w"
  return 0
}

# --- Regras protegidas e conferências do git (decisions/0075) -------

# Caminhos que a IA nunca escreve nem cita no terminal, um por linha:
# a pasta do módulo (salvo quando o módulo é o projeto, ou um fica
# dentro do outro), o arquivo de declaração do projeto, a configuração
# e os vigias do git do projeto, e os que o projeto declarar (peça 16).
caminhos_protegidos() {
  local m proj gd p
  if [[ -n "${CAMINHOS_PROTEGIDOS_CACHE+x}" ]]; then printf '%s\n' "$CAMINHOS_PROTEGIDOS_CACHE"; return 0; fi
  m=$(modulo_dir); proj=$(normalize_path "$HOST_PROJECT_DIR")
  if [[ -n "$proj" ]] && ! caminho_dentro_de "$proj" "$m" && ! caminho_dentro_de "$m" "$proj"; then
    printf '%s\n' "$m"
  fi
  p=$(instructions_file_path); [[ -n "$p" ]] && printf '%s\n' "$(normalize_path "$p")"
  if [[ -n "$proj" ]]; then
    gd=$(git -C "$proj" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
    [[ -n "$gd" ]] && printf '%s\n%s\n' "$(normalize_path "$gd")/config" "$(normalize_path "$gd")/hooks"
  fi
  while IFS= read -r p; do
    [[ -n "$p" ]] && caminho_absoluto "$p" "$proj"
  done < <(protegidos_declarados)
}

# 0 = o caminho absoluto $1 é, ou fica dentro de, um caminho protegido.
caminho_protegido() {
  local p
  [[ -z "$1" ]] && return 1
  while IFS= read -r p; do
    [[ -n "$p" ]] && caminho_dentro_de "$1" "$p" && return 0
  done < <(caminhos_protegidos)
  return 1
}

# Caminho protegido escrito em algum lugar do texto $1 (inclusive dentro
# de outra palavra, como código entre aspas): na forma absoluta, relativa
# à pasta principal do projeto, ou a partir da pasta pessoal ("~/",
# "$HOME/"); vazio se nenhum. Vale também o texto sem aspas e sem barra
# invertida: o shell junta "nome.j''son" ou "nome.j\son" num nome só.
texto_cita_protegido() {
  local t p proj casa forma t0
  t0="$1"; t0="${t0//\'/}"; t0="${t0//\"/}"; t0="${t0//\\/}"
  t="$(normalize_path "$1")"$'\n'"$t0"; proj=$(normalize_path "$HOST_PROJECT_DIR"); casa=$(normalize_path "$HOME")
  while IFS= read -r p; do
    [[ -z "$p" ]] && continue
    for forma in "$p" \
                 "$( [[ -n "$proj" && "$p" == "$proj/"* ]] && printf '%s' "${p#"$proj"/}" )" \
                 "$( [[ -n "$casa" && "$p" == "$casa/"* ]] && printf '~/%s' "${p#"$casa"/}" )" \
                 "$( [[ -n "$casa" && "$p" == "$casa/"* ]] && printf '$HOME/%s' "${p#"$casa"/}" )"; do
      [[ -n "$forma" && "$t" == *"$forma"* ]] && { printf '%s' "$p"; return 0; }
    done
  done < <(caminhos_protegidos)
  return 1
}

# Palavras reservadas do shell no começo do pedaço não são programa:
# tira "if", "then", "else", "elif", "do", "while", "until", "!", "{",
# "time"; pedaço que é só "fi", "done", "esac", "}" ou cabeçalho de
# "for"/"select" não roda programa (PEDACO_PALAVRAS fica vazio).
pedaco_sem_palavras_reservadas() {
  while [[ ${#PEDACO_PALAVRAS[@]} -gt 0 ]]; do
    case "${PEDACO_PALAVRAS[0]}" in
      if|then|else|elif|do|while|until|'!'|'{'|time) PEDACO_PALAVRAS=("${PEDACO_PALAVRAS[@]:1}") ;;
      fi|done|esac|'}'|for|select) PEDACO_PALAVRAS=(); return 0 ;;
      *) return 0 ;;
    esac
  done
}

# --- Leitura de um comando git ---------------------------------------
#
# Um pedaço de comando git, palavra por palavra, como o próprio git lê:
# opções globais antes do subcomando, apelido (alias) trocado pelo que ele
# quer dizer, opção longa abreviada (o git aceita qualquer começo que só
# uma opção tenha).

# Opções globais do git que levam o valor na palavra seguinte (conferido
# no git 2.47.3); as outras levam o valor junto ("--opção=valor") ou
# nenhum.
GIT_OPCOES_GLOBAIS_COM_VALOR=" -C -c --git-dir --work-tree --namespace --config-env --attr-source "

# Lê as palavras ($2...) de um pedaço git, rodando na pasta $1. Guarda:
# GIT_PASTA (pasta onde o git roda, com cada -C), GIT_CONFIG_EM_LINHA
# (cada "chave=valor" de -c e --config-env; o valor de --config-env, que
# vem de variável de ambiente, fica "@ambiente"), GIT_SUB e GIT_ARGS.
# Falha (1) se o pedaço não roda git.
git_pedaco_ler() {
  local i w v
  local -a ws=("${@:2}")
  GIT_SUB=""; GIT_ARGS=(); GIT_PASTA="$1"; GIT_CONFIG_EM_LINHA=()
  [[ ${#ws[@]} -gt 0 && "${ws[0]##*/}" == "git" ]] || return 1
  i=1
  while (( i < ${#ws[@]} )); do
    w="${ws[i]}"
    case "$w" in
      -C) GIT_PASTA=$(caminho_absoluto "${ws[i+1]}" "$GIT_PASTA"); ((i += 2)); continue ;;
      -c) GIT_CONFIG_EM_LINHA+=("${ws[i+1]}"); ((i += 2)); continue ;;
      -c*) GIT_CONFIG_EM_LINHA+=("${w:2}"); ((i++)); continue ;;
      --config-env) v="${ws[i+1]}"; GIT_CONFIG_EM_LINHA+=("${v%%=*}=@ambiente"); ((i += 2)); continue ;;
      --config-env=*) v="${w#--config-env=}"; GIT_CONFIG_EM_LINHA+=("${v%%=*}=@ambiente"); ((i++)); continue ;;
      -*) [[ "$GIT_OPCOES_GLOBAIS_COM_VALOR" == *" $w "* ]] && ((i++)); ((i++)); continue ;;
      *) GIT_SUB="$w"; GIT_ARGS=("${ws[@]:i+1}"); return 0 ;;
    esac
  done
  return 0
}

# 0 = $1 é comando do próprio git (embutido ou instalado com ele) -- um
# apelido com esse nome o git nunca usa.
git_comando_proprio() {
  [[ -n "${GIT_COMANDOS_CACHE+x}" ]] || GIT_COMANDOS_CACHE=" $(git --list-cmds=builtins,main 2>/dev/null | tr '\n' ' ') "
  [[ "$GIT_COMANDOS_CACHE" == *" $1 "* ]]
}

# Valor do apelido $1 do git, na pasta $2: o definido em linha neste
# comando (GIT_CONFIG_EM_LINHA, o último vale), senão o da configuração.
# Vazio se não há.
git_apelido() {
  local kv k v=""
  for kv in "${GIT_CONFIG_EM_LINHA[@]}"; do
    k="${kv%%=*}"
    [[ "${k,,}" == "alias.${1,,}" ]] && v="${kv#*=}"
  done
  [[ -z "$v" ]] && v=$(git -C "$2" config --get "alias.$1" 2>/dev/null)
  printf '%s' "$v"
}

# Palavras de um texto de comando simples, separadas por NUL, como
# pedaco_analisar as lê (aspas agrupam), sem mexer no estado de quem chama.
palavras_do_texto() (
  pedaco_analisar "$1"
  [[ ${#PEDACO_PALAVRAS[@]} -gt 0 ]] && printf '%s\0' "${PEDACO_PALAVRAS[@]}"
)

# Troca o apelido em GIT_SUB pelo que ele quer dizer, até 5 vezes
# (apelido de apelido). Apelido de shell ("!comando") fica em
# GIT_APELIDO_SHELL, com o resto das palavras -- quem chama confere esse
# texto como um comando inteiro.
git_pedaco_expandir_apelido() {
  local n=0 valor
  local -a novas
  GIT_APELIDO_SHELL=""
  while (( n < 5 )) && [[ -n "$GIT_SUB" ]] && ! git_comando_proprio "$GIT_SUB"; do
    valor=$(git_apelido "$GIT_SUB" "$GIT_PASTA")
    [[ -z "$valor" ]] && return 0
    if [[ "$valor" == '!'* ]]; then
      GIT_APELIDO_SHELL="${valor:1} ${GIT_ARGS[*]}"
      GIT_SUB=""; GIT_ARGS=()
      return 0
    fi
    mapfile -t -d '' novas < <(palavras_do_texto "$valor")
    [[ ${#novas[@]} -eq 0 ]] && return 0
    GIT_SUB="${novas[0]}"; GIT_ARGS=("${novas[@]:1}" "${GIT_ARGS[@]}")
    ((n++))
  done
}

# 0 = a palavra $1 é --no-verify ou um começo dele que o git aceita como
# abreviação (--no-verif, --no-veri...); os começos que também são de
# outra opção o git recusa, então barrar todos não muda nada.
e_no_verify() { [[ "$1" =~ ^--no-v(e(r(i(f(y)?)?)?)?)?$ ]]; }

# 0 = a chave de configuração $1 liga os vigias do git ou o módulo, ou
# traz configuração de outro arquivo (include.path, includeIf.<cond>.path
# -- que pode trazer qualquer uma das outras).
chave_liga_conferencias() { local k="${1,,}"; [[ "$k" == core.hookspath* || "$k" == conformidade.* || "$k" == include.path || "$k" == includeif.*.path ]]; }

# Motivo, se o pedaço (PEDACO_PALAVRAS; texto cru em $1; pasta $2) pula ou
# desliga as conferências do git: --no-verify (ou -n no commit), em
# qualquer abreviação; configuração que liga os vigias (core.hooksPath)
# ou o módulo (conformidade.*), em git config, em linha (-c,
# --config-env) ou por variável de ambiente; apelido do git que faz
# qualquer uma dessas coisas -- usado ou definido no comando, ou já
# definido na configuração. Vazio se não. $3: profundidade (apelido que
# chama comando que usa apelido).
git_conferencia_desligada() {
  local raw="$1" pasta="${2:-$(normalize_path "$(entrada pasta-atual)")}" prof="${3:-0}"
  if [[ "$raw" =~ (^|[[:space:]])GIT_CONFIG[A-Z_]*= ]]; then echo "configuração do git por variável de ambiente"; return 0; fi
  git_palavras_desligam "$pasta" "$prof" "${PEDACO_PALAVRAS[@]}"
}

# O texto $1 (um comando inteiro, de um apelido ou de um valor de
# configuração), rodando na pasta $2, pula ou desliga as conferências?
# Motivo do primeiro pedaço que faz isso.
texto_desliga_conferencias() (
  local pedaco r
  (( $3 > 5 )) && return 0
  while IFS= read -r -d '' pedaco; do
    pedaco_analisar "$pedaco"
    pedaco_sem_palavras_reservadas
    r=$(git_conferencia_desligada "$pedaco" "$2" "$3")
    [[ -n "$r" ]] && { printf '%s\n' "$r"; return 0; }
  done < <(comando_pedacos "$1")
)

git_palavras_desligam() {
  local pasta="$1" prof="$2" kv k v w i r sub
  shift 2
  git_pedaco_ler "$pasta" "$@" || return 0
  # Configuração em linha: a que liga os vigias ou o módulo, e o apelido
  # cujo valor desliga (o de variável de ambiente não dá pra conferir).
  for kv in "${GIT_CONFIG_EM_LINHA[@]}"; do
    k="${kv%%=*}"; v="${kv#*=}"
    chave_liga_conferencias "$k" && { echo "git -c $k"; return 0; }
    if [[ "${k,,}" == alias.* ]]; then
      [[ "$v" == "@ambiente" ]] && { echo "apelido do git por variável de ambiente ($k)"; return 0; }
      r=$(valor_de_apelido_desliga "$v" "$GIT_PASTA" "$prof")
      [[ -n "$r" ]] && { echo "apelido $k: $r"; return 0; }
    fi
  done
  local pasta_git="$GIT_PASTA"
  git_pedaco_expandir_apelido
  if [[ -n "$GIT_APELIDO_SHELL" ]]; then
    r=$(texto_desliga_conferencias "$GIT_APELIDO_SHELL" "$GIT_PASTA" $((prof + 1)))
    [[ -n "$r" ]] && { echo "apelido do git: $r"; return 0; }
    return 0
  fi
  sub="$GIT_SUB"
  [[ -z "$sub" ]] && return 0
  for ((i = 0; i < ${#GIT_ARGS[@]}; i++)); do
    w="${GIT_ARGS[i]}"
    [[ "$w" == "--" ]] && break
    e_no_verify "$w" && { echo "git $sub $w"; return 0; }
    case "$sub" in
      config)
        chave_liga_conferencias "$w" && { echo "git config $w"; return 0; }
        if [[ "${w,,}" == alias.* && -n "${GIT_ARGS[i+1]:-}" ]]; then
          r=$(valor_de_apelido_desliga "${GIT_ARGS[i+1]}" "$pasta_git" "$prof")
          [[ -n "$r" ]] && { echo "git config $w: $r"; return 0; }
        fi
        ;;
      commit)
        [[ "$w" =~ ^-[A-Za-z]*n[A-Za-z]*$ ]] && { echo "git commit $w"; return 0; } ;;
    esac
  done
  return 0
}

# O valor $1 de um apelido do git (pasta $2), usado como comando, pula ou
# desliga as conferências? Motivo; vazio se não.
valor_de_apelido_desliga() {
  local -a ws
  if [[ "$1" == '!'* ]]; then
    texto_desliga_conferencias "${1:1}" "$2" $(($3 + 1))
    return 0
  fi
  mapfile -t -d '' ws < <(palavras_do_texto "$1")
  [[ ${#ws[@]} -eq 0 ]] && return 0
  ( git_palavras_desligam "$2" $(($3 + 1)) git "${ws[@]}" )
}

# --- Reescrita de branch num comando de terminal ----------------------
#
# Branches cuja história um comando de terminal reescreve ou apaga, uma
# por linha -- "*" quando o comando pode mexer em qualquer branch
# (push --mirror, update-ref --stdin, filter-branch). Conta, em cada
# pedaço git (apelido trocado pelo que ele quer dizer): rebase (a branch
# atual, ou a branch dada depois da base); commit --amend; reset --hard,
# e reset de qualquer modo que leva a branch atual a outro commit; push
# forçado (-f, --force, --force-with-lease, +<ref>) ou que apaga
# (:<ref>, --delete), pela branch de destino; branch -f, -d/-D, -m/-M,
# -c/-C, pela branch que muda ou some; update-ref de refs/heads/<b> ou
# de HEAD; checkout -B, switch -C e worktree add -B, pela branch
# recriada; pull --rebase; fetch forçado pra uma branch local. $2: pasta
# onde o comando roda.
comando_reescritas() (
  local pedaco
  while IFS= read -r -d '' pedaco; do
    pedaco_analisar "$pedaco"
    pedaco_sem_palavras_reservadas
    git_pedaco_ler "${2:-.}" "${PEDACO_PALAVRAS[@]}" || continue
    git_pedaco_expandir_apelido
    if [[ -n "$GIT_APELIDO_SHELL" ]]; then
      comando_reescritas "$GIT_APELIDO_SHELL" "$GIT_PASTA"
      continue
    fi
    git_reescritas_do_pedaco
  done < <(comando_pedacos "$1") | sort -u
)

# Opções de cada subcomando que levam o valor na palavra seguinte -- pra
# não confundir o valor com um argumento.
git_opcoes_com_valor() {
  case "$1" in
    push) echo " -o --push-option --repo --receive-pack --exec " ;;
    branch) echo " -u --set-upstream-to --contains --no-contains --merged --no-merged --points-at --sort --format " ;;
    rebase) echo " --onto -s --strategy -X --strategy-option -x --exec " ;;
    checkout|switch) echo " -b -c --orphan " ;;
    update-ref) echo " -m " ;;
    fetch|pull) echo " -o --server-option --upload-pack --depth -s --strategy -X --strategy-option " ;;
    worktree) echo " -b --reason " ;;
    *) echo " " ;;
  esac
}

# Reescritas do pedaço git já lido (GIT_SUB, GIT_ARGS, GIT_PASTA).
git_reescritas_do_pedaco() {
  local i w sub="$GIT_SUB" valor_op forcado=false apaga=false todas=false move=false copia=false emenda=false duro=false continua=false
  local refaz="" atual dst src r
  local -a pos=()
  valor_op=$(git_opcoes_com_valor "$sub")
  for ((i = 0; i < ${#GIT_ARGS[@]}; i++)); do
    w="${GIT_ARGS[i]}"
    if [[ "$w" == "--" ]]; then
      [[ "$sub" == reset ]] && break
      pos+=("${GIT_ARGS[@]:i+1}"); break
    fi
    case "$w" in
      --force|--force-with-lease|--force-with-lease=*) forcado=true; continue ;;
      --mirror) todas=true; continue ;;
      --all) [[ "$sub" == push ]] && todas=true; continue ;;
      --delete) apaga=true; continue ;;
      --amend) emenda=true; continue ;;
      --hard) duro=true; continue ;;
      --rebase|--rebase=true|--rebase=merges|--rebase=interactive|--rebase=i|--rebase=m) [[ "$sub" == pull ]] && refaz=sim; continue ;;
      --force-create) refaz="${GIT_ARGS[i+1]:-}"; ((i++)); continue ;;
      --move) move=true; continue ;;
      --copy) copia=true; continue ;;
      --stdin) [[ "$sub" == update-ref ]] && todas=true; continue ;;
      --continue|--abort|--skip|--quit|--edit-todo) continua=true; continue ;;
      --*=*) continue ;;
      --*) [[ "$valor_op" == *" $w "* ]] && ((i++)); continue ;;
      -?*)
        case "$sub" in
          checkout|worktree) [[ "$w" == -B* ]] && { refaz="${w:2}"; [[ -z "$refaz" ]] && { refaz="${GIT_ARGS[i+1]:-}"; ((i++)); }; continue; } ;;
          switch) [[ "$w" == -C* ]] && { refaz="${w:2}"; [[ -z "$refaz" ]] && { refaz="${GIT_ARGS[i+1]:-}"; ((i++)); }; continue; } ;;
          branch)
            [[ "$w" =~ ^-[A-Za-z]*[fMC] ]] && forcado=true
            [[ "$w" =~ ^-[A-Za-z]*[dD] ]] && apaga=true
            [[ "$w" =~ ^-[A-Za-z]*[mM] ]] && move=true
            [[ "$w" =~ ^-[A-Za-z]*[cC] ]] && copia=true
            ;;
          push) [[ "$w" =~ ^-[A-Za-z]*f ]] && forcado=true; [[ "$w" =~ ^-[A-Za-z]*d ]] && apaga=true ;;
          update-ref) [[ "$w" == -d ]] && apaga=true ;;
          pull) [[ "$w" =~ ^-[A-Za-z]*r ]] && refaz=sim ;;
          fetch) [[ "$w" =~ ^-[A-Za-z]*f ]] && forcado=true ;;
        esac
        [[ "$valor_op" == *" $w "* ]] && ((i++))
        continue ;;
    esac
    pos+=("$w")
  done
  atual=$(git -C "$GIT_PASTA" symbolic-ref --quiet --short HEAD 2>/dev/null)
  # No meio de um rebase a pasta fica sem branch: a que está sendo
  # refeita é a que o próprio git anotou.
  if [[ -z "$atual" ]]; then
    for r in rebase-merge rebase-apply; do
      r=$(git -C "$GIT_PASTA" rev-parse --git-path "$r/head-name" 2>/dev/null)
      [[ -n "$r" && "$r" != /* ]] && r="$GIT_PASTA/$r"
      [[ -f "$r" ]] && { atual=$(sed 's#^refs/heads/##' "$r"); break; }
    done
  fi
  case "$sub" in
    rebase)
      [[ -n "$atual" ]] && echo "$atual"
      ! $continua && [[ ${#pos[@]} -ge 2 ]] && echo "${pos[1]}"
      ;;
    commit) $emenda && [[ -n "$atual" ]] && echo "$atual" ;;
    reset)
      if $duro; then [[ -n "$atual" ]] && echo "$atual"
      elif [[ ${#pos[@]} -gt 0 && -n "$atual" ]]; then
        r=$(git -C "$GIT_PASTA" rev-parse --verify -q "${pos[0]}^{commit}" 2>/dev/null)
        [[ -n "$r" && "$r" != "$(git -C "$GIT_PASTA" rev-parse --verify -q HEAD 2>/dev/null)" ]] && echo "$atual"
      fi
      ;;
    push)
      $todas && { $forcado || $apaga || [[ " ${GIT_ARGS[*]} " == *" --mirror "* ]]; } && echo "*"
      if [[ ${#pos[@]} -le 1 ]]; then
        $forcado && [[ -n "$atual" ]] && echo "$atual"
      else
        for r in "${pos[@]:1}"; do
          local mais=false
          [[ "$r" == +* ]] && { mais=true; r="${r:1}"; }
          if [[ "$r" == *:* ]]; then src="${r%%:*}"; dst="${r#*:}"; else src="$r"; dst="$r"; fi
          [[ "$dst" == HEAD && -n "$atual" ]] && dst="$atual"
          dst="${dst#refs/heads/}"
          [[ -z "$dst" ]] && continue
          if $forcado || $mais || $apaga || [[ -z "$src" ]]; then echo "$dst"; fi
        done
      fi
      ;;
    branch)
      if $apaga; then printf '%s\n' "${pos[@]}"
      elif $move || $copia; then
        if [[ ${#pos[@]} -ge 2 ]]; then echo "${pos[1]}"; $move && echo "${pos[0]}"
        elif [[ ${#pos[@]} -eq 1 ]]; then echo "${pos[0]}"; $move && [[ -n "$atual" ]] && echo "$atual"; fi
      elif $forcado && [[ ${#pos[@]} -ge 1 ]]; then echo "${pos[0]}"
      fi
      ;;
    update-ref)
      $todas && echo "*"
      if [[ ${#pos[@]} -ge 1 ]]; then
        r="${pos[0]}"
        if [[ "$r" == HEAD ]]; then [[ -n "$atual" ]] && echo "$atual"
        elif [[ "$r" == refs/heads/* ]]; then echo "${r#refs/heads/}"
        fi
      fi
      ;;
    checkout|switch) [[ -n "$refaz" ]] && echo "$refaz" ;;
    worktree) [[ "${pos[0]:-}" == add && -n "$refaz" ]] && echo "$refaz" ;;
    pull) [[ "$refaz" == sim && -n "$atual" ]] && echo "$atual" ;;
    fetch)
      for r in "${pos[@]:1}"; do
        local mais=false
        [[ "$r" == +* ]] && { mais=true; r="${r:1}"; }
        [[ "$r" == *:* ]] || continue
        dst="${r#*:}"; dst="${dst#refs/heads/}"
        [[ -n "$dst" ]] && { $mais || $forcado; } && echo "$dst"
      done
      ;;
    filter-branch|filter-repo) echo "*" ;;
  esac
  return 0
}

# Branches que cada "git merge" do comando $1 (pasta $2) traz, uma por
# linha -- os argumentos do merge, sem as opções nem o valor delas
# (-m "<mensagem>", -F <arquivo>, -s/-X <estratégia>...). Merge que só
# continua ou desfaz um já começado (--continue, --abort, --quit) não traz
# nada.
git_alvos_de_merge() (
  local pedaco i w
  local -a alvos
  while IFS= read -r -d '' pedaco; do
    pedaco_analisar "$pedaco"
    pedaco_sem_palavras_reservadas
    git_pedaco_ler "${2:-.}" "${PEDACO_PALAVRAS[@]}" || continue
    git_pedaco_expandir_apelido
    [[ "$GIT_SUB" == merge ]] || continue
    alvos=()
    for ((i = 0; i < ${#GIT_ARGS[@]}; i++)); do
      w="${GIT_ARGS[i]}"
      case "$w" in
        --continue|--abort|--quit) alvos=(); break ;;
        -m|--message|-F|--file|-s|--strategy|-X|--strategy-option|--into-name|--cleanup) ((i++)) ;;
        --) alvos+=("${GIT_ARGS[@]:i+1}"); break ;;
        -*) ;;
        *) alvos+=("$w") ;;
      esac
    done
    [[ ${#alvos[@]} -gt 0 ]] && printf '%s\n' "${alvos[@]}"
  done < <(comando_pedacos "$1")
)
