# ADR 0051 — Ganchos de julgamento e revisores de PR descobrem convenção em tempo de execução

*Em resumo:* os quatro ganchos tipo `agent` (`PreToolUse` bloco
`Write|Edit`, três do evento `Stop`) e os cinco assistentes de
`.claude/agents/` (quatro revisores de PR, `fiscal-claude-md`) deixam
de citar nome de pasta, documento ou branch fixo -- cada um, ao rodar,
descobre a convenção declarada pelo projeto hospedeiro chamando
`lib/convencao.sh` via Bash, ou resolvendo a branch de integração por
`git symbolic-ref --short refs/remotes/origin/HEAD`. Fecha o item 3 de
`tasks.md`, antes deferido.

## Status

Aceito.

## Contexto

A rodada de 19-12-2026 (sete peças genéricas, decisions/0039 a 0050)
cobriu só os ganchos tipo `command`, que dão `source` direto em
`lib/convencao.sh`. Os ganchos tipo `agent` e os assistentes chamados
manualmente continuaram com nome de pasta/documento/branch escrito
direto no prompt (`modulos/<mod>/docs/concept.md`, `architecture.md`,
`develop`, texto de `MANUAL.md` citado verbatim, "módulo motor" como
exemplo específico de projeto), quebrando o mesmo princípio ("zero
opinião de projeto dentro do código do módulo") que o resto do sistema
já segue.

Achado à parte, revelado na mesma auditoria: os quatro ganchos `agent`
se autorreferenciavam como `modulos/conformidade/decisions/0014`/
`modulos/conformidade/docs/concept.md`, presumindo caminho fixo de
instalação deste próprio módulo -- incompatível com decisions/0036
(localização de instalação livre), independente desta rodada. Ver
achado correspondente em `findings.md`.

Alternativas reais consideradas:

- **Declarar uma peça genérica nova, específica pra prompt de agente**
  -- descartada: um gancho `agent` já roda como sessão com acesso a
  Bash (confirmado pelos próprios prompts existentes, que já chamam
  `Read`/`Bash`/`git`); chamar as funções já existentes de
  `lib/convencao.sh` direto, via `source` dentro do próprio Bash do
  agente, reaproveita o motor sem precisar de nenhuma peça nova.
- **Deixar hardcoded, por decisão deliberada** (opção levantada em
  `tasks.md`, item 3) -- descartada, decisão explícita: nenhuma parte
  deste módulo deveria presumir estrutura de projeto, nem as camadas
  de julgamento.
- **Resolver a branch de integração por configuração declarada** (peça
  nova) -- descartada: `git symbolic-ref --short refs/remotes/origin/HEAD`
  já resolve isso de forma nativa, sem precisar de declaração nova;
  quando a resolução falha (sem remoto, ou `HEAD` do remoto não
  definido), o mecanismo devolve pergunta explícita, nunca branch
  assumida -- mesmo princípio de "julgamento vira pergunta" já seguido
  pelo resto do módulo.

## Decisão

Os quatro prompts `agent` em `.claude/settings.json` e os cinco
arquivos em `.claude/agents/` passam a incluir, no ponto relevante, uma
chamada Bash que dá `source` em `lib/common.sh` e `lib/convencao.sh` e
roda `artefatos_linhas`/`sincronias_linhas` -- o gancho `Write|Edit`
cruza, além disso, o `file_path` da edição contra os caminhos-modelo
descobertos pra achar id e escopo correspondentes. Os julgamentos A/B/C
desse gancho passam a ser descritos em termos do que a convenção
declara (artefato que outro depende dele; documento sem exceção
auto-declarada de tom pessoal; artefato do mesmo escopo, sem a parte já
coberta mecanicamente por `so-ponteiro=sim`), nunca em termos de nome
fixo. A branch de integração (usada pelos quatro revisores de PR e pelo
skill `/revisar-pr`) passa a ser resolvida por
`git symbolic-ref --short refs/remotes/origin/HEAD`; falha nessa
resolução vira pergunta explícita, nunca branch assumida (`develop`,
`main` ou qualquer outra). Autorreferências ao próprio módulo
(`modulos/conformidade/decisions/NNNN`) trocadas por menção sem caminho
fixo ("achado já registrado nas decisões deste módulo"). Exemplo
específico de projeto (`módulo motor`, citação verbatim de `MANUAL.md`)
removido dos revisores, preservando a intenção original de cada
julgamento (teste decorado, valor fixo embutido, coerência de conjunto,
referência cruzada faltando).

## Consequências

- `python3 -m json.tool` sem erro em `.claude/settings.json` depois de
  cada edição.
- Teste isolado, fora do fluxo real de gancho: as funções de descoberta
  (`artefatos_linhas`, `sincronias_linhas`, `artefato_casar_caminho`,
  `artefato_pais`, `artefato_ultimo_do_escopo_violado`) rodadas contra
  uma cópia de teste de um projeto hospedeiro real (estrutura do módulo
  `motor`, arquivo de instruções chamado `MANUAL.md`, não `CLAUDE.md`)
  -- resolveram id e escopo corretamente a partir de um caminho real
  (`modulos/motor/docs/concept.md` → `concept motor`), seguiram a
  cadeia de dependência (`architecture` → `concept`), e detectaram a
  violação de último-do-escopo esperada (editar `architecture.md`
  depois de `handoff.md` já tocado no mesmo escopo). Nenhum dos quatro
  ganchos `agent` nem os cinco assistentes foi visto rodando de verdade
  dentro do fluxo real de uma ferramenta (mesma limitação de sempre,
  ver `tasks.md`) -- só a lógica de descoberta que eles agora chamam.
- Projeto hospedeiro sem nenhum artefato/sincronia declarado: os
  julgamentos A e C do gancho de edição não têm onde se aplicar (seguem
  só com B); os revisores de PR caem pra alcance mais largo (`**/*.md`)
  ou julgamento direto, sem presumir estrutura.
- Achado à parte, fora do escopo desta ADR: o lembrete do evento
  `SessionStart` (matcher `compact`), em `.claude/settings.json`,
  continua citando `CLAUDE.md`, `develop`/`main` e `handoff.md` por
  nome fixo, dentro de um gancho `command` (texto solto, não um prompt
  de IA) -- não tocado nesta rodada, ver `tasks.md`.
