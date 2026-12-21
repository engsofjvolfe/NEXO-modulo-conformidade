---
description: Revisa a tarefa atual (tudo o que ela mexeu desde a branch de integração do projeto, já salvo em commit ou ainda não) chamando quatro assistentes especializados em paralelo, e devolve os achados de cada um pra confirmação -- nunca corrige nada sozinho.
---

Quando este comando for chamado:

1. Descubra, pela biblioteca do módulo, a branch de integração deste
   repositório (a declarada pelo projeto; sem declaração, a branch
   padrão do remoto) e todo arquivo que esta tarefa mexeu, já salvo em
   commit ou ainda não -- a revisão roda antes do commit, então o
   trabalho ainda não salvo também entra (decisions/0065). Rode a partir
   do diretório atual (a pasta de trabalho da tarefa):
   ```bash
   PROJ="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}"; export HOST_PROJECT_DIR="$PROJ"
   LIB="$PROJ/.claude/hooks/lib"; M="$PROJ/.claude/conformidade-caminho"; [ -f "$M" ] && [ -f "$PROJ/$(head -n 1 "$M")/.claude/hooks/lib/common.sh" ] && LIB="$PROJ/$(head -n 1 "$M")/.claude/hooks/lib"
   source "$LIB/common.sh" 2>/dev/null; source "$LIB/convencao.sh" 2>/dev/null
   AQUI="$(git rev-parse --show-toplevel)"
   branch_integracao_da_tarefa "$AQUI"
   tarefa_arquivos_alterados "$AQUI"
   ```
   Nunca assuma um nome fixo (`develop`, `main` ou qualquer outro): se
   a branch de integração vier vazia, pergunte explicitamente a quem
   pediu a revisão qual é -- nunca decida sozinho nem assuma um valor.
2. Chame, na MESMA mensagem, em paralelo, os quatro assistentes de
   revisão, cada um recebendo explicitamente a branch de integração e
   a lista de arquivos da tarefa resolvidas no passo 1:
   `revisor-referencias-cruzadas` (pedindo, também explicitamente, o
   alcance "repositório inteiro" -- esse assistente também é chamado,
   noutro momento, com o alcance "módulo atual", e nunca decide
   sozinho qual dos dois usar), `revisor-testes`,
   `revisor-visao-de-conjunto`, `revisor-valores-fixos`.
3. Espere o resultado dos quatro. Apresente pra quem pediu a revisão,
   agrupado por assistente, exatamente o que cada um devolveu -- sem
   resumir, sem filtrar, sem decidir sozinho qual achado é relevante.
   Se um assistente não achou nada, diga isso também.
4. Depois de apresentar os quatro resultados, registre que a revisão
   rodou:
   ```bash
   echo "$(date -u +%FT%TZ) revisao-de-pr executada" >> .claude/hooks/state/pr-review-log.txt
   ```

Nunca corrija nada sozinho a partir do que os assistentes apontarem --
cada achado é uma pergunta em aberto, devolvida pra quem pediu a
revisão decidir.
