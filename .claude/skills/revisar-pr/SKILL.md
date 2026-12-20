---
description: Revisa o PR atual (mudanças desde a branch de integração do projeto) chamando quatro assistentes especializados em paralelo, e devolve os achados de cada um pra confirmação -- nunca corrige nada sozinho.
---

Quando este comando for chamado:

1. Descubra a branch de integração deste repositório (a base de
   comparação do PR) -- nunca assuma um nome fixo (`develop`, `main` ou
   qualquer outro): rode `git symbolic-ref --short refs/remotes/origin/HEAD`
   e tire o prefixo `origin/`. Se o comando falhar (sem remoto
   configurado, ou HEAD do remoto não definido), pergunte explicitamente
   a quem pediu a revisão qual é a branch de integração -- nunca decida
   sozinho nem assuma um valor.
2. Com a branch de integração resolvida (`<base>`), descubra o
   intervalo de mudanças desta tarefa a partir do diretório atual (a
   worktree da tarefa): `git diff <base>...HEAD --stat`.
3. Chame, na MESMA mensagem, em paralelo, os quatro assistentes de
   revisão de PR, cada um recebendo explicitamente a branch de
   integração resolvida no passo 1 e o intervalo de mudanças do passo
   2: `revisor-referencias-cruzadas` (pedindo, também explicitamente, o
   alcance "repositório inteiro" -- esse assistente também é chamado,
   noutro momento, com o alcance "módulo atual", e nunca decide
   sozinho qual dos dois usar), `revisor-testes`,
   `revisor-visao-de-conjunto`, `revisor-valores-fixos`.
4. Espere o resultado dos quatro. Apresente pra quem pediu a revisão,
   agrupado por assistente, exatamente o que cada um devolveu -- sem
   resumir, sem filtrar, sem decidir sozinho qual achado é relevante.
   Se um assistente não achou nada, diga isso também.
5. Depois de apresentar os quatro resultados, registre que a revisão
   rodou:
   ```bash
   echo "$(date -u +%FT%TZ) revisao-de-pr executada" >> .claude/hooks/state/pr-review-log.txt
   ```

Nunca corrija nada sozinho a partir do que os assistentes apontarem --
cada achado é uma pergunta em aberto, devolvida pra quem pediu a
revisão decidir.
