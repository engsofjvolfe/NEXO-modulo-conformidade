# ADR 0057 — Ganchos de julgamento restantes chamam subagente real, nunca gancho `agent` nativo

*Em resumo:* o auditor final (evento `Stop`) e a checagem de conteúdo
repetido entre documentos (antes julgamento C do gancho `Write|Edit`)
continuam existindo -- mas o gancho nativo `"type": "agent"` que os
chamava é substituído por um script comum (`"type": "command"`, nunca
afetado pelo modo automático) que exige prova, em disco, de que um
SUBAGENTE de verdade (ferramenta Agent comum -- a mesma que já chama
os quatro revisores de PR) rodou depois da última mudança relevante.
Sem prova fresca, bloqueia e instrui a chamar o subagente certo.

## Status

Substituído pelo ADR-0060.

## Contexto

Achado ao vivo, confirmado pelo condutor desta rodada, com erro real
colado na conversa ("Read tool denied", "Bash commands also blocked",
"Transcript file (2.5MB) exceeds Read tool[...] limit"): gancho nativo
`"type": "agent"` dispara uma sub-sessão separada do Claude Code, que
perde acesso a ferramenta quando a sessão principal está no modo
automático -- já reconhecido como limite técnico em `concept.md`,
"Limites reconhecidos", antes desta ADR. Some-se a isso um segundo
defeito, independente: esse tipo de gancho, ao tentar ler o transcript
inteiro de uma vez (exigência do próprio `pre_mandatory_reading_guard`
original, hoje `dispatch_pretooluse.sh`), trava sozinho quando o
arquivo já cresceu além do limite de uma chamada de Read -- sem rota
de saída, só repete o erro, reformulado, a cada tentativa de terminar
a resposta.

O condutor rejeitou duas propostas antes de chegar nesta: (1) "o
próprio agente principal responde a pergunta de julgamento sozinho" --
rejeitada por ele mesmo: anularia o propósito inteiro de uma segunda
opinião independente, já que o agente principal é exatamente quem
poderia estar errando ou cortando caminho; (2) "mover a checagem de
conteúdo repetido pro momento de escrever código" -- rejeitada: não
mostra se o FLUXO declarado está sendo seguido, e arrisca hardcodar
"código" como categoria especial, contra o princípio de agnosticismo
do módulo.

Alternativas reais consideradas pra correção final:

- **Reescrever o gancho `agent` pra ler o transcript em pedaços
  (offset/limit)** -- resolveria só o segundo defeito (arquivo grande),
  nunca o primeiro (acesso a ferramenta no modo automático), que é
  estrutural do próprio tipo de gancho nativo.
- **Chamar o subagente de dentro do PRÓPRIO gancho `command`, via
  algum mecanismo batch** -- descartada: gancho `command` é só `bash`,
  sem acesso à ferramenta Agent (essa ferramenta só existe pro agente
  principal, dentro da conversa) -- não dá pra um script invocar um
  subagente sozinho, só pedir que o agente principal o faça.

## Decisão

Dois scripts novos, mesmo padrão já confirmado funcionando neste
módulo pro `/revisar-pr` (`pr-review-log.txt` vs. `edit-order.log`,
`pre_pr_review_check.sh`):

- `stop_auditor_final_check.sh` (evento `Stop`, `"type": "command"`):
  compara o último registro de `auditor-final-log.txt` (por sessão)
  contra o último registro de `edit-order.log`; sem registro mais novo
  que a última edição, bloqueia, instruindo a chamar o subagente
  `auditor-final` (novo, `.claude/agents/auditor-final.md`) -- mesma
  instrução que o gancho `agent` antigo já tinha (ler o arquivo de
  instruções real do projeto do zero, conferir regra objetiva com git,
  gerar pergunta pra cada regra de julgamento), só que agora lendo o
  transcript em pedaços (offset/limit) quando for grande, e gravando a
  própria prova, por conta própria, como último passo da instrução.
- Checagem de conteúdo repetido movida pra dentro de
  `dispatch_pretooluse.sh` (seção de segurança de edição, junto das
  outras sete peças), comparando `conteudo-repetido-log.txt` (por
  sessão, uma linha por escopo já checado) contra a última edição
  daquele MESMO escopo em `edit-order.log`; sem registro novo o
  bastante, bloqueia, instruindo a chamar o subagente
  `revisor-conteudo-duplicado` (novo, mais estreito que
  `revisor-referencias-cruzadas` -- aquele cobre o PR inteiro contra o
  repositório todo; este cobre só o escopo da edição atual contra os
  outros artefatos do MESMO escopo).

Julgamentos A (escolha real sem ADR) e B (tom pessoal), antes também
no gancho `Write|Edit`, são removidos sem substituto -- já cobertos
mecanicamente: A pelo portão por contagem sobre código (peça 7,
decisions/0054), B pelo padrão declarável (peça 5, já usado desde a
rodada anterior).

## Consequências

- `bash -n` sem erro nos dois scripts novos e em
  `dispatch_pretooluse.sh`; `python3 -m json.tool` sem erro em
  `.claude/settings.json`; `grep -c '"type": "agent"'` ali: zero.
- Teste isolado: com `edit-order.log` tendo uma entrada mais nova que
  qualquer entrada em `auditor-final-log.txt`/`conteudo-repetido-log.txt`
  (ou os dois ausentes), os dois scripts bloqueiam (`exit 2`), citando
  o subagente certo pelo nome; com um registro fabricado mais novo que
  a última edição, liberam (`exit 0`).
- Nenhum teste cobre a CHAMADA real do subagente (ferramenta Agent)
  nem a leitura em pedaços de um transcript genuinamente grande --
  exige o fluxo real do Claude Code, fora do alcance desta sessão.
  Registrado em `tasks.md` como pendência de confirmação ao vivo, mesma
  categoria do resto do módulo.
- `revisor-conteudo-duplicado.md` é assistente novo, não reaproveita
  `revisor-referencias-cruzadas.md` -- os dois fazem perguntas
  diferentes (duplicação dentro do mesmo escopo vs. relação faltando
  entre módulos distintos); risco de um dia divergirem na forma de
  reportar, aceito por ora, sem ADR própria pra unificação.

## Nota de acompanhamento, 20-12-2026

*Em resumo:* o risco de divergência registrado acima foi corrigido --
os dois assistentes viram um só.

*Em detalhe técnico:* `revisor-conteudo-duplicado.md` apagado;
`revisor-referencias-cruzadas.md` passa a cobrir os dois alcances
("repositório inteiro", comportamento original sem mudança; "módulo
atual", o que antes era o assistente separado), escolhidos por quem
chama -- mesma definição, mesma lista de passos de descoberta da
convenção, nunca duas que podem se afastar uma da outra com o tempo.
`dispatch_pretooluse.sh` e `docs/architecture.md` atualizados pro nome
único; a linha do changelog de `architecture.md` que citava o
assistente antigo (versão 0.15.0) não foi reescrita -- descreve
corretamente o que existia naquele momento.
