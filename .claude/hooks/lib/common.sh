#!/bin/bash
# lib/common.sh
#
# Funções compartilhadas por todos os scripts de hook deste projeto.
# Todo script começa com:
#   source "$(dirname "$0")/lib/common.sh"
#   read_input

# Nome genérico pra onde o projeto hospedeiro está -- a ferramenta de
# IA hospedeira entrega esse caminho por uma variável de ambiente
# própria (hoje, CLAUDE_PROJECT_DIR, do Claude Code); só esta linha
# conhece esse nome. Trocar de ferramenta de IA hospedeira muda só
# aqui, nunca no resto dos scripts.
HOST_PROJECT_DIR="${HOST_PROJECT_DIR:-$CLAUDE_PROJECT_DIR}"

STATE_DIR="${HOST_PROJECT_DIR}/.claude/hooks/state"
ARCHIVE_DIR="${STATE_DIR}/arquivo"
SESSIONS_DIR="${STATE_DIR}/sessions"

# Só estes quatro ficam soltos na raiz de STATE_DIR, de verdade
# compartilhados entre toda sessão passada, presente e futura --
# histórico permanente (overrides, revisão de PR, preview, comando
# Bash), nunca "estado da sessão atual". Todo o resto (a ficha de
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
OVERRIDES_LOG="${STATE_DIR}/overrides.log"
PREVIEW_LOG="${STATE_DIR}/preview-sessions.log"
PR_REVIEW_LOG="${STATE_DIR}/pr-review-log.txt"

mkdir -p "$STATE_DIR" "$ARCHIVE_DIR" "$SESSIONS_DIR"

# Limite de idade (segundos) de uma pasta de sessão parada antes da
# varredura mecânica (sweep_stale_sessions) arquivar ela -- rede de
# segurança só pra sessão que travou ou foi fechada à força, sem
# disparar o evento SessionEnd (ver session_end_archive.sh, que cobre
# o caso normal). Mecânico de propósito: só olha "a pasta está parada
# há mais tempo que isto", nunca julgamento sobre se a sessão "ainda
# importa".
SESSION_STALE_SECONDS=$((3 * 24 * 60 * 60))

# Caminho completo de cada variável "desta sessão" -- recalculado
# sempre que read_input() roda (toda invocação de gancho chama
# read_input logo depois de dar source neste arquivo), porque só
# depois de ler o JSON de entrada é que SESSION_ID existe. Nenhuma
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
  CONFIRM_DIR="${SESSION_STATE_DIR}/confirmations"
  PENDING_QUESTION_DIR="${SESSION_STATE_DIR}/pending-question"
  SYNTHESIS_FILE="${SESSION_STATE_DIR}/synthesis.json"
  EDIT_LOG="${SESSION_STATE_DIR}/edit-order.log"
  READ_LOG="${SESSION_STATE_DIR}/read-log.txt"
  PARTIAL_READ_LOG="${SESSION_STATE_DIR}/partial-read-log.txt"
  BASH_COMMAND_LOG="${SESSION_STATE_DIR}/bash-command-log.txt"
  mkdir -p "$CONFIRM_DIR" "$PENDING_QUESTION_DIR"
}

# Move (nunca apaga) a pasta inteira de estado de UMA sessão pro
# arquivo histórico -- mesma filosofia já usada nos diários antigos
# ("o diário nunca é substituído", ver comentário mais abaixo): a
# sessão termina, mas a prova do que ela fez continua disponível pra
# investigar depois, só tirada do caminho das checagens "desta
# sessão". Chamada tanto pelo encerramento normal (session_end_archive.sh,
# evento SessionEnd) quanto pela varredura mecânica (sweep_stale_sessions).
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
# (session_start_reset.sh): qualquer pasta de sessão (exceto a desta
# sessão atual) parada há mais que SESSION_STALE_SECONDS vai pro
# arquivo. Cobre a sessão que travou, foi fechada à força, ou por
# qualquer outro motivo nunca disparou SessionEnd -- sem isso, essa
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
# (lote de Read em paralelo, cada uma disparando seu próprio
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

# Todo hook deste projeto lê o JSON de entrada via jq (função field()
# abaixo). Sem jq instalado, "field" falha e devolve string vazia --
# em silêncio, porque field() redireciona o erro do jq pra /dev/null
# de propósito (evita que uma chave ausente no JSON vire ruído). Sem
# esta checagem, um hook inteiro "roda" sem checar nada de verdade e
# sem nenhum aviso -- falha travando (fail closed) em vez de falhar
# em silêncio (fail open). Achado ao vivo nesta máquina (jq ausente),
# confirmado por teste real.
require_jq() {
  if ! command -v jq >/dev/null 2>&1; then
    block "jq ausente" "jq não está instalado -- todo hook deste projeto depende dele pra ler o JSON de entrada, e sem ele as checagens não travam nada de verdade (silêncio, não segurança). Instale jq (ver COMO-USAR.md, seção Pré-requisito) antes de continuar."
  fi
}

# Lê todo o stdin uma vez (só dá pra ler uma vez por processo) e
# guarda em $HOOK_INPUT pro resto do script usar.
read_input() {
  require_jq
  HOOK_INPUT=$(cat)
  SESSION_ID=$(field '.session_id')
  init_session_state
}

# Atalho pra extrair um campo do JSON de entrada com jq.
# Uso: field '.tool_input.command'
field() {
  echo "$HOOK_INPUT" | jq -r "$1 // empty" 2>/dev/null
}

# Tradutores do formato de entrada da ferramenta de IA hospedeira pra
# nome genérico -- nenhum script de gancho, fora deste arquivo, chama
# field() com um caminho de JSON específico de uma ferramenta. Só esta
# função (e as poucas chamadas a field() aqui dentro) sabe a forma real
# da entrada; o resto do módulo só conhece estes nomes.
hook_tool_name() { field '.tool_name'; }
hook_command() { field '.tool_input.command'; }
hook_file_path() { field '.tool_input.file_path'; }
hook_new_content() { field '.tool_input.content'; }
hook_old_string() { field '.tool_input.old_string'; }
hook_new_string() { field '.tool_input.new_string'; }
hook_cwd() { field '.cwd'; }
hook_transcript_path() { field '.transcript_path'; }
hook_worktree_name() { field '.name'; }
hook_new_worktree_name() { field '.tool_input.name'; }
hook_exit_code() { field '.tool_response.exit_code'; }
hook_read_offset() { field '.tool_input.offset'; }
hook_read_limit() { field '.tool_input.limit'; }
hook_search_path() { field '.tool_input.path'; }
hook_search_pattern() { field '.tool_input.pattern'; }
hook_last_assistant_message() { field '.last_assistant_message'; }
hook_user_prompt() { field '.prompt'; }
hook_worktree_path() { field '.worktree_path'; }
# Preenchido quando a chamada vem de um assistente (subagente ou
# verificador tipo agent), nunca da sessao principal -- decisions/0067.
hook_agent_id() { field '.agent_id'; }

# Linha de status (evento "statusLine", formato de entrada diferente
# de todo o resto -- nunca tool_name/tool_input) -- mesma regra: só
# esta função lê o formato cru, o resto usa nomes genéricos.
read_statusline_input() {
  HOOK_INPUT=$(cat)
  STATUSLINE_CWD=$(field '.workspace.current_dir // .cwd // empty')
  STATUSLINE_WORKTREE=$(field '.workspace.git_worktree // .worktree.name // empty')
  STATUSLINE_PR_NUMBER=$(field '.pr.number // empty')
  STATUSLINE_PR_REVIEW_STATE=$(field '.pr.review_state // empty')
  SESSION_ID=$(field '.session_id // empty')
}

# Existe autorização ativa pra ESTA mensagem? (escrita pelo hook
# user_prompt_submit.sh, que roda antes de qualquer outro hook nesta
# resposta)
is_authorized() {
  [[ -s "$AUTH_FILE" ]]
}

authorized_reason() {
  [[ -f "$AUTH_FILE" ]] && cat "$AUTH_FILE"
}

# Confirmação pontual, mais estreita que AUTORIZO-TRAVA -- resolve só
# UM ponto de checagem específico, sem liberar o resto do gancho, ao
# contrário de AUTORIZO-TRAVA (bypass geral, checado uma vez no topo
# do script). Escrita por user_prompt_submit.sh quando SUA mensagem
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

# Windows usa "\" como separador de caminho; as checagens deste projeto
# comparam substring com "/" (padrão Unix, usado nas regras do
# CLAUDE.md). Sem normalizar, uma checagem como '"$CWD" contém
# "/.claude/worktrees/"' nunca bate contra um caminho do Windows tipo
# "H:\...\.claude\worktrees\...", mesmo estando de verdade dentro da
# worktree -- bloqueando toda edição por engano. Usar em todo caminho
# (cwd, file_path) antes de comparar ou gravar em log.
normalize_path() {
  echo "${1//\\//}"
}

# Compara dois caminhos ignorando maiúscula/minúscula, depois de
# normalizar a barra de cada um. Necessário porque, no Windows, a letra
# de unidade do mesmo diretório pode chegar em caixas diferentes
# dependendo de quem informou o caminho -- o "cwd" que o Claude Code
# manda pro hook e o caminho que "git worktree list" devolve para essa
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
# leitura/frescor na síntese (synthesis_set, synthesis_set_bytes,
# synthesis_fresh_bytes, synthesis_any_fresh_bytes_with_prefix).
# Sem isso, duas grafias do mesmo caminho (ex.: letra de unidade do
# Windows em caixas diferentes -- ver paths_equal) geram chaves
# diferentes para o mesmo arquivo, e uma releitura de verdade não é
# reconhecida como fresca.
path_key() {
  local n
  n=$(normalize_path "$1")
  echo "${n,,}"
}

# Lista de leitura obrigatória -- lida direto do arquivo de instruções
# do projeto hospedeiro, localizado via marcador dedicado (ver
# instructions_file_path, lib/convencao.sh), nunca escrita à mão aqui
# dentro. O trecho relevante é extraído por instructions_section
# (lib/convencao.sh), que generaliza o par de marcadores fixos que
# existia antes só para este bloco -- sem o marcador de caminho, ou
# sem o bloco dentro do arquivo, a lista vem vazia e este mecanismo
# não exige nada. Formato único dentro do trecho marcado: link
# markdown ("[texto](caminho)"), exigindo sempre uma chamada de Read
# real e registrada, mesma regra de frescor por token de qualquer
# outro arquivo do projeto (ver decisions/0023) -- inclusive os itens
# que o Claude Code também importa sozinho no início da sessão (esse
# import automático não tem forma mecânica confiável de ser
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
  local pilha=()
  local IFS='/'
  for parte in $combinado; do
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
# ainda sem leitura completa *fresca* (por tokens estimados,
# decisions/0023) nesta sessão. Consulta a ficha (síntese), nunca
# relendo o diário inteiro. Vazio se todos foram lidos, de forma
# fresca -- ou se a lista veio vazia.
first_unread_mandatory_doc() {
  local doc
  while IFS= read -r doc; do
    [[ -z "$doc" ]] && continue
    if ! synthesis_fresh_bytes "leitura_bytes.$(path_key "$doc")" "$TRANSCRIPT" "$LIMIAR_TOKENS_FRESCOR"; then
      echo "$doc"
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

BLOCK_REMINDER="Claude: conte isso pra pessoa, em poucas palavras, e pare -- nunca tente contornar, nunca decida sozinho que é engano. Só a pessoa destrava, escrevendo a frase de autorização na própria mensagem dela -- você nunca escreve essa frase."

# Bloqueia a ação atual com uma mensagem explicando o porquê -- $1 é o
# rótulo curto do ponto de checagem (ex.: "releitura"), $2 é a
# explicação completa mostrada pra pessoa decidir; o aviso padrão
# (BLOCK_REMINDER) entra sozinho, sempre, sem quem chama block()
# precisar repetir essa parte.
block() {
  echo "[$1] $2 $BLOCK_REMINDER" >&2
  exit 2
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

# Um caminho de arquivo/pasta é parte da ferramenta interna acima?
# Compara prefixo, depois de normalizar barra e remover barra inicial
# (caminho pode chegar absoluto, ex. "H:/.../modulos/conformidade/x", ou
# relativo, ex. "modulos/conformidade/x" -- checa só o final relevante).
is_internal_tooling_path() {
  local caminho rel
  caminho=$(normalize_path "$1")
  [[ -z "$caminho" ]] && return 1
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    case "$caminho" in
      "$rel"|"$rel"/*|*"/${rel}"|*"/${rel}"/*) return 0 ;;
    esac
  done < <(internal_tooling_paths)
  return 1
}

# Mesma checagem, pra um comando Bash inteiro (não um único caminho) --
# usada quando a ferramenta é "Bash", em vez de "Read"/"Write"/"Edit"
# com um "file_path" só. Aceita se QUALQUER caminho da lista aparecer em
# algum lugar do texto do comando -- mais solto que is_internal_tooling_path
# de propósito (um comando pode ter vários argumentos, redirecionamento,
# pipe; exigir que o comando inteiro comece com o caminho bloquearia
# comandos legítimos como "cd modulos/conformidade && ...", "ls -la
# .claude/hooks", "diff a b" com "a"/"b" dentro de .claude/).
command_touches_internal_tooling() {
  local comando="$1" rel
  [[ -z "$comando" ]] && return 1
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    case "$comando" in
      *"$rel"*) return 0 ;;
    esac
  done < <(internal_tooling_paths)
  return 1
}

worktree_link_paths() {
  local rel
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    [[ -e "${HOST_PROJECT_DIR}/${rel}" ]] && echo "$rel"
  done < <(internal_tooling_paths)
}

# Cria, se ainda não existir, um atalho de cada pasta OU arquivo acima,
# dentro da worktree informada, apontando pra pasta/arquivo real da
# pasta principal. Idempotente. Dois mecanismos, conforme o sistema:
# - Windows (Git Bash/MSYS, com cygpath e powershell.exe disponíveis):
#   pasta usa junction, arquivo usa link físico (hard link) -- nenhum
#   dos dois exige privilégio de administrador nem Modo desenvolvedor,
#   ao contrário de link simbólico nesse sistema (link simbólico de
#   arquivo também exigiria; link físico não, por ser outro mecanismo
#   do próprio sistema de arquivo NTFS, restrito a arquivo, nunca pasta
#   -- por isso os dois tipos, nunca um só). Caminho convertido pra
#   absoluto do Windows (cygpath -w) antes de repassar pro PowerShell,
#   que é outro processo, fora do ambiente MSYS, e não entende caminho
#   estilo Git Bash.
# - Qualquer outro sistema (Linux, macOS): link simbólico comum
#   (ln -s), sem exigir nenhum programa externo -- mesmo comando serve
#   pra pasta ou arquivo, sem distinção.
ensure_worktree_links() {
  local wt_path
  wt_path=$(normalize_path "$1")
  [[ -z "$wt_path" ]] && return 0
  paths_equal "$wt_path" "$HOST_PROJECT_DIR" && return 0
  # Só cria atalho quando wt_path é, de verdade, a raiz de uma worktree
  # -- exatamente ".../.claude/worktrees/<nome>", sem nenhuma subpasta
  # depois do nome. Sem essa checagem, qualquer cwd usado num comando
  # era tratado como se fosse uma worktree nova, plantando atalho
  # dentro dessa subpasta comum.
  case "$wt_path" in
    */.claude/worktrees/*/*) return 0 ;;
    */.claude/worktrees/*) ;;
    *) return 0 ;;
  esac

  local tem_windows=0
  if command -v cygpath >/dev/null 2>&1 && command -v powershell.exe >/dev/null 2>&1; then
    tem_windows=1
  fi

  local rel target link target_win link_win
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    target="${HOST_PROJECT_DIR}/${rel}"
    link="${wt_path}/${rel}"
    [[ -e "$target" ]] || continue
    [[ -e "$link" ]] && continue
    mkdir -p "$(dirname "$link")"
    if [[ "$tem_windows" -eq 1 ]]; then
      target_win=$(cygpath -w "$target" 2>/dev/null) || continue
      link_win=$(cygpath -w "$link" 2>/dev/null) || continue
      if [[ -d "$target" ]]; then
        powershell.exe -NoProfile -Command "New-Item -ItemType Junction -Path '${link_win}' -Target '${target_win}'" >/dev/null 2>&1
      else
        powershell.exe -NoProfile -Command "New-Item -ItemType HardLink -Path '${link_win}' -Target '${target_win}'" >/dev/null 2>&1
      fi
      echo "$(date -u +%FT%TZ) ${rel} -> ${target_win} (worktree ${wt_path})" >> "${STATE_DIR}/worktree-links.log"
    else
      ln -s "$target" "$link" 2>/dev/null
      echo "$(date -u +%FT%TZ) ${rel} -> ${target} (worktree ${wt_path}, link simbolico)" >> "${STATE_DIR}/worktree-links.log"
    fi
  done < <(worktree_link_paths)
}

# --- Frescor por volume de conversa (tokens estimados) --------------
#
# synthesis_fresh (acima) mede frescor contando AÇÕES da ficha -- bom
# pra saber "já fiz X nesta sessão", mas não pra saber "ainda lembro do
# CONTEÚDO de um arquivo que li", porque uma única ação pode ficar
# separada da leitura por uma quantidade enorme de texto (resposta
# longa, investigação extensa, ou a compactação nativa do Claude Code
# -- o resumo automático que a própria ferramenta gera quando a
# conversa fica comprida demais pra caber na janela de contexto do
# modelo). O número de ações não muda com isso; o volume de texto sim.
#
# Esta medida conta bytes do arquivo de transcrição da sessão desde a
# última leitura completa de um arquivo específico, converte pra uma
# estimativa de tokens (~4 caracteres por token, aproximação padrão da
# indústria) e compara contra um limite real, documentado: a Anthropic
# usa 150 mil tokens como padrão pra disparar compactação automática em
# conversas longas. Depois desse volume de conversa, o conteúdo de uma
# leitura anterior deixa de estar garantido palavra por palavra no
# contexto do modelo -- pode ter virado resumo.
#
# Regra geral deste projeto: não existe "já li antes, não precisa
# mais" -- toda leitura vale só enquanto estiver fresca, mesma
# pergunta sempre, pra todo arquivo, sem exceção pros documentos
# obrigatórios. Esta é a medida de frescor usada pra decidir se uma
# releitura completa é exigida antes de editar/escrever ou de ler só
# um pedaço (offset/limit) de qualquer arquivo.
CHARS_POR_TOKEN_ESTIMADO=4
LIMIAR_TOKENS_FRESCOR=150000

transcript_chars() {
  local transcript="$1"
  [[ -n "$transcript" && -f "$transcript" ]] || { echo 0; return; }
  wc -c < "$transcript" | tr -d ' '
}

synthesis_set_bytes() {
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

synthesis_get_bytes() {
  local chave="$1"
  synthesis_init
  jq -r --arg k "$chave" '.fatos[$k] // empty' "$SYNTHESIS_FILE" 2>/dev/null
}

# Uma leitura completa anterior de um arquivo ainda está dentro do
# limite de tokens estimados desde que foi feita? Falha (devolve 1) se
# nunca houve leitura completa registrada pra essa chave.
synthesis_fresh_bytes() {
  local chave="$1" transcript="$2" limite_tokens="$3"
  local bytes_na_leitura bytes_agora tokens_passados
  bytes_na_leitura=$(synthesis_get_bytes "$chave")
  [[ -z "$bytes_na_leitura" ]] && return 1
  bytes_agora=$(transcript_chars "$transcript")
  tokens_passados=$(( (bytes_agora - bytes_na_leitura) / CHARS_POR_TOKEN_ESTIMADO ))
  [[ "$tokens_passados" -lt 0 ]] && tokens_passados=0
  [[ "$tokens_passados" -le "$limite_tokens" ]]
}

# Igual synthesis_any_fresh_with_prefix, mas usando frescor por bytes
# em vez de por número de ações -- pra quando o "documento anterior" da
# cadeia não tem nome de arquivo fixo (ex.: schemas/, que pode ter
# qualquer nome de arquivo dentro).
synthesis_any_fresh_bytes_with_prefix() {
  local prefixo="$1" transcript="$2" limite_tokens="$3"
  synthesis_init
  local chave
  while IFS= read -r chave; do
    chave="${chave%$'\r'}"
    [[ -z "$chave" ]] && continue
    if synthesis_fresh_bytes "$chave" "$transcript" "$limite_tokens"; then
      return 0
    fi
  done < <(jq -r --arg p "$prefixo" '.fatos | keys[] | select(startswith($p))' "$SYNTHESIS_FILE" 2>/dev/null)
  return 1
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

# 0 = algum pedaço git do comando reescreve histórico: subcomando
# rebase; commit com --amend; reset com --hard; push com -f/--force
# (inclusive --force-with-lease); branch com -f/--force (move a ponta
# de uma branch). Opções globais antes do subcomando (-C <pasta>,
# -c <chave=valor>, --opção) e atribuição de variável antes do git são
# puladas.
comando_reescreve_historico() {
  local seg resto sub args
  while IFS= read -r seg; do
    seg=$(printf '%s' "$seg" | sed -E 's/^([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*//')
    [[ "$seg" =~ ^git([[:space:]]|$) ]] || continue
    resto="${seg#git}"
    while :; do
      if [[ "$resto" =~ ^[[:space:]]+-[Cc][[:space:]]+[^[:space:]]+(.*)$ ]]; then
        resto="${BASH_REMATCH[1]}"
      elif [[ "$resto" =~ ^[[:space:]]+-[^[:space:]]*(.*)$ ]]; then
        resto="${BASH_REMATCH[1]}"
      else
        break
      fi
    done
    sub=$(printf '%s' "$resto" | awk '{print $1}')
    args=" $(printf '%s' "$resto" | sed -E 's/^[[:space:]]*[^[:space:]]+//') "
    case "$sub" in
      rebase) return 0 ;;
      commit) [[ "$args" =~ [[:space:]]--amend([[:space:]]|=) ]] && return 0 ;;
      reset) [[ "$args" =~ [[:space:]]--hard([[:space:]]|=) ]] && return 0 ;;
      push|branch)
        [[ "$args" =~ [[:space:]]--force([[:space:]]|=|-) ]] && return 0
        [[ "$args" =~ [[:space:]]-[A-Za-z]*f[A-Za-z]*[[:space:]] ]] && return 0
        ;;
    esac
  done < <(comando_segmentos "$1")
  return 1
}

# --- settings.json do projeto que chama o módulo (decisions/0066) -----
#
# O projeto chama o módulo; nada do módulo é copiado pra dentro dele.
# Monta, a partir do .claude/settings.json do módulo, o settings.json
# do lado do projeto: cada gancho chamado direto da pasta do módulo, sem
# nenhum gancho tipo "agent" e sem permissões (julgamento e permissão são
# sempre regra de cada projeto -- os do repositório do módulo ficam só
# nele). Uso: scripts/instalar.sh.
settings_do_projeto() {
  local origem="$1" modulo="$2"
  jq --arg m "$modulo" '
    del(.permissions)
    | (if .hooks then
      .hooks |= (
        with_entries(.value |= (map(.hooks |= map(select(.type != "agent"))) | map(select((.hooks | length) > 0))))
        | with_entries(select((.value | length) > 0))
      )
    else . end)
    | walk(if type == "string" then gsub("bash \\$\\{CLAUDE_PROJECT_DIR\\}/\\.claude/hooks/(?<f>[^ ]+)"; "bash \"" + $m + "/.claude/hooks/" + .f + "\"") else . end)
  ' "$origem"
}
