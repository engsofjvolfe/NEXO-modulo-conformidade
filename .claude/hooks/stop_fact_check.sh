#!/bin/bash
# stop_fact_check.sh -- evento: Stop
#
# Três fatos puros (lista de worktree sem sobra, git status limpo,
# base do PR na branch de integração declarada, peça 8) -- conferidos
# por script, sem IA nenhuma: fato mecânico vira script que confere e
# barra, sem perguntar nada (concept.md, Escopo). Julgamento nunca mora
# aqui -- fica nos ganchos tipo "agent" do settings.json, cada um com
# uma pergunta só, olhando só o pedaço que recebe.
#
# Trava de verdade, não só aviso: pesquisa direta na documentação
# oficial do Claude Code confirmou que "exit 2" é o único mecanismo de
# bloqueio garantido em qualquer evento, incluindo Stop, com a
# mensagem lida do stderr -- e que "additionalContext" (usado antes
# aqui) não bloqueia nada, só aparece como texto que pode ser seguido
# ou ignorado. Como os três fatos abaixo são objetivos (sem
# julgamento), block() aqui é seguro; AUTORIZO-TRAVA continua
# liberando, pra não travar sem saída num caso excepcional real (por
# exemplo, uma worktree "esquecida" que ainda está em uso de
# propósito).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

if is_authorized; then
  log_override "stop_fact_check" "$(authorized_reason)"
  exit 0
fi

CWD=$(normalize_path "$(hook_cwd)")
CONTEXT=""

# 1) Worktree já mesclada na branch de integração (peça 8) e esquecida
# (arquivo de instruções do projeto: "rodar git worktree list de vez
# em quando pra conferir que não sobrou nenhuma"). Mesclada = a branch
# da worktree já está contida na branch de integração (git branch
# --merged <integracao> já a lista). Sem branch de integração
# declarada, esta checagem simplesmente não aciona nada.
#
# A pasta principal do repositório nunca entra nessa lista, mesmo
# quando a própria branch dela já está contida na branch de
# integração -- ela nunca é uma worktree de tarefa esquecida pra
# remover. Dois filtros, não um só: (a) paths_equal contra $CWD
# (lib/common.sh, não "==" direto -- letra de unidade em caixas
# diferentes no Windows não pode quebrar a comparação) cobre o caso
# comum, checagem rodando da própria pasta principal; (b) branch
# protegida (peça 8) cobre o caso desta sessão -- rodando de dentro de
# uma worktree de TAREFA, $CWD nunca é igual à pasta principal, e
# "git branch --merged <integracao>" sempre lista a própria branch de
# integração (todo branch é ancestral de si mesmo), então sem o filtro
# (b) a pasta principal aparecia, por engano, como "worktree esquecida"
# -- achado ao vivo, confirmado pelo próprio gancho disparando errado
# nesta sessão.
BRANCH_INTEGRACAO=$(branch_do_papel "integracao")
if [[ -n "$BRANCH_INTEGRACAO" ]]; then
  MERGED_BRANCHES=$(git -C "$CWD" branch --merged "$BRANCH_INTEGRACAO" --format='%(refname:short)' 2>/dev/null)
  STALE_WORKTREES=""
  while IFS= read -r line; do
    WT_PATH=$(echo "$line" | awk '{print $1}')
    WT_BRANCH=$(echo "$line" | grep -oE '\[[^]]+\]' | tr -d '[]')
    [[ -z "$WT_BRANCH" ]] && continue
    branch_e_protegida "$WT_BRANCH" && continue
    paths_equal "$WT_PATH" "$CWD" && continue
    # Só conta como "já mesclada e esquecida" se a branch tiver pelo
    # menos um commit próprio -- uma branch sem commit ainda é idêntica
    # à branch de integração, "--merged" a lista mesmo sem nenhuma
    # mesclagem real ter acontecido.
    COMMITS_PROPRIOS=$(git -C "$CWD" rev-list --count "${BRANCH_INTEGRACAO}..${WT_BRANCH}" 2>/dev/null)
    [[ "${COMMITS_PROPRIOS:-0}" -eq 0 ]] && continue
    if echo "$MERGED_BRANCHES" | grep -qxF "$WT_BRANCH"; then
      STALE_WORKTREES+="  - $WT_PATH (branch '$WT_BRANCH', já mesclada em $BRANCH_INTEGRACAO)"$'\n'
    fi
  done < <(git -C "$CWD" worktree list 2>/dev/null)
  if [[ -n "$STALE_WORKTREES" ]]; then
    CONTEXT+="FATO: existe worktree já mesclada em $BRANCH_INTEGRACAO e não removida:"$'\n'"$STALE_WORKTREES"
  fi
fi

# 2) Entrega com repositório limpo -- padrão declarado pelo projeto
# sobre o comando que abre o PR (peca 5, superficie=comando,
# valor=@git-status-limpo), em dispatch_pretooluse.sh, seção 1b --
# nunca por palavra da resposta (decisions/0063).
LAST_MSG=$(hook_last_assistant_message)

# 3) Base do PR -- fato objetivo (nunca pergunta), só quando a
# resposta menciona PR. Nome de branch estável/de integração (peça 8)
# nunca fixo aqui -- sem as duas declaradas, esta checagem não aciona.
BRANCH_ESTAVEL=$(branch_do_papel "estavel")
if [[ -n "$BRANCH_ESTAVEL" ]] && echo "$LAST_MSG" | grep -Eiq '\bPR\b|pull request'; then
  PR_JSON=$(gh pr view --json baseRefName,url 2>/dev/null)
  if [[ -n "$PR_JSON" ]]; then
    BASE=$(echo "$PR_JSON" | jq -r '.baseRefName // empty')
    if [[ "$BASE" == "$BRANCH_ESTAVEL" ]]; then
      CONTEXT+="FATO: PR aberto com base em '$BRANCH_ESTAVEL' (branch estável)${BRANCH_INTEGRACAO:+ -- nunca permitido, sempre '$BRANCH_INTEGRACAO'}."$'\n'
    fi
  fi
fi

if [[ -n "$CONTEXT" ]]; then
  # Resolver qualquer um dos três fatos acima (commitar, remover
  # worktree, trocar base do PR) é decisão de quem conduz a sessão,
  # nunca decidida sozinha aqui -- então isso só é perguntado uma vez
  # (ver question_already_asked, lib/common.sh); perguntar de novo, a
  # cada tentativa de terminar a resposta, sem nenhuma mensagem nova
  # da pessoa no meio, só obrigaria a resposta a continuar escrevendo
  # sem nada novo pra dizer, sem nunca deixar a sessão parar de verdade
  # esperando ela.
  if ! question_already_asked "stop-fact-check"; then
    mark_question_asked "stop-fact-check" "$CONTEXT"
    block "fato conferido" "$CONTEXT
Corrija antes de terminar a resposta. Se algum destes itens for engano ou exceção real, use AUTORIZO-TRAVA: <motivo> na próxima mensagem."
  fi
fi

exit 0
