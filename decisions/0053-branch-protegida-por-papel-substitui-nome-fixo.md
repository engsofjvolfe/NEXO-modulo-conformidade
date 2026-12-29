# ADR 0053 — Branch protegida por papel substitui nome fixo em todo o módulo

*Em resumo:* nova peça (a oitava) -- `branch-protegida:` -- substitui
toda referência a `develop`/`main` espalhada pelo módulo (regras de
git, status de sessão, criação/correção de worktree, lembrete de
pós-compactação, hooks nativos do git). Fecha, de vez, o achado
registrado em `tasks.md` sobre o lembrete de `SessionStart` ainda
citar nome fixo -- a auditoria completa encontrou nove arquivos
afetados, não só esse lembrete.

## Status

Aceito.

## Contexto

Decisão explícita do condutor desta rodada: "nada vai citar nome
nenhum, o módulo é agnóstico, totalmente." Auditoria (grep por
`\bdevelop\b`/`\bmain\b` em todo `.claude/hooks/*.sh`,
`.claude/settings.json`, `scripts/hooks/*`) encontrou hardcode em:
`dispatch_pretooluse.sh` (regras de git -- reescrita, commit direto,
`--no-ff`, base de PR, merge sem PR, worktree a partir de ref local),
`dispatch_posttooluse.sh` (lembrete de pós-merge), `user_prompt_submit.sh`
(frase de autorização `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN`),
`.claude/settings.json` (lembrete do evento `SessionStart`,
matcher `compact`), `statusline.sh`, `stop_fact_check.sh` (worktree
mesclada esquecida, base de PR), `worktree_create_setup.sh`,
`post_enterworktree_fix.sh`, e os hooks nativos do git
`scripts/hooks/pre-push`/`pre-rebase`. `FRASES-DE-CONFIRMACAO.md`
também citava os dois nomes na documentação da frase.

Dois papéis distintos emergiram do próprio comportamento já existente,
não inventados do zero: uma branch onde todo trabalho de tarefa se
acumula ("integração" -- ganha `--no-ff`, exigência de PR, resolução
de worktree por `origin/<nome>`), e uma branch que só recebe dela, por
decisão separada ("estável" -- ganha só "nunca é base direta de PR").
Toda branch declarada, com ou sem papel, ganha as duas regras comuns
(nunca reescrita, nunca commit direto).

Alternativas reais consideradas:

- **Lista simples, sem papel** (`branch-protegida: <nome>`, sem mais
  nada) -- descartada: perderia a distinção entre "nunca reescrita/
  commitada direto" (vale pra qualquer uma) e os reforços específicos
  de cada papel (`--no-ff`/PR/worktree só fazem sentido pra quem recebe
  merge de tarefa; "nunca base de PR" só faz sentido pra quem só
  recebe da outra).
- **Resolver "branch de integração" via `git symbolic-ref`, como
  decisions/0051 já faz pros revisores de PR** -- descartada aqui: essa
  resolução automática existe porque o revisor só PRECISA saber pra
  onde apontar o diff, sem exigir declaração; as regras de git desta
  ADR (bloquear reescrita, exigir `--no-ff`, etc.) são comportamento
  prescritivo, não descoberta -- o projeto precisa declarar
  explicitamente quais branches protege, e com qual papel, porque
  `origin/HEAD` não diz nada sobre proteção nem sobre existir uma
  segunda branch "estável".
- **Renomear a frase `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN`
  internamente, mantendo o texto visível** -- descartada: a frase em
  si, exatamente por precisar ser digitada por quem conduz a sessão,
  não pode citar nome que não existe mais no projeto -- teria o mesmo
  problema que motivou toda esta ADR. Renomeada pra
  `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA`, registrada em
  `FRASES-DE-CONFIRMACAO.md`.

## Decisão

Bloco `<!-- conformidade-branches-protegidas-inicio/fim -->`, com
`branch-protegida: <nome> [papel=integracao|estavel]`. Três funções
novas em `lib/convencao.sh` (`branch_e_protegida`, `branch_do_papel`,
`branches_protegidas_nomes`), usadas por todo arquivo listado acima no
lugar do nome fixo -- sem nenhuma branch declarada, nenhuma dessas
checagens aciona. `scripts/hooks/pre-push`/`pre-rebase` (fora do
Claude Code) dão `source` em `lib/common.sh`/`lib/convencao.sh` só pra
essa checagem, sem chamar `read_input`/`field` (dependem de `jq` e de
entrada JSON que hooks nativos do git nunca recebem). O lembrete de
`SessionStart` (matcher `compact`) deixa de ser `echo` de texto fixo,
vira `session_start_reminder_compact.sh`, que monta o lembrete citando
o arquivo de instruções real (via `instructions_file_relpath`) e as
branches protegidas declaradas (via `branches_protegidas_nomes`) --
nunca enumera regra específica de conteúdo do projeto (isso seria
opinião, não estrutura).

## Consequências

- `python3 -m json.tool` sem erro em `.claude/settings.json`; `bash -n`
  sem erro em todos os scripts tocados.
- Teste isolado, contra um repositório Git sintético, com
  `branch-protegida: integracao papel=integracao` e
  `branch-protegida: estavel papel=estavel` declaradas: `branch_e_protegida`
  e `branch_do_papel` resolveram certo pros dois nomes (nenhum dos
  dois é `develop`/`main`, prova direta de agnosticismo); uma tentativa
  real de `git rebase -i` na branch `integracao`, rodada através do
  `dispatch_pretooluse.sh` de verdade (JSON fabricado, chamada direta
  via `bash`, fora do fluxo real do Claude Code), bloqueou com
  `exit 2`, citando o nome real declarado. Nenhum teste dentro do fluxo
  real de uma ferramenta do Claude Code (mesma limitação de sempre).
- Grep final por `\bdevelop\b`/`\bmain\b`/`CLAUDE\.md` sobre todo
  `.claude/hooks/*.sh`, `.claude/settings.json` e `scripts/hooks/*`:
  nenhuma ocorrência fora de comentário explicando histórico/contexto
  (ex.: "antes desta ADR, o código usava nome fixo"). Comentário
  histórico não é comportamento nem mensagem voltada a quem usa o
  módulo -- fora do escopo de "zero opinião de projeto" no sentido
  estrito, mas registrado aqui pra transparência.
- `.claude/agents/`/`.claude/settings.json` (ganchos tipo `agent`, já
  generalizados em decisions/0051) não precisaram de mudança nova --
  já descobrem convenção em tempo de execução, incluindo o que peça 8
  declarar.

## Nota de acompanhamento, 28-12-2026

*Em resumo:* o commit direto é barrado também pelo vigia do git `pre-commit`; a cópia do remoto da branch de integração deixa de ter nome fixo, e o primeiro commit de um repositório passa.

*Em detalhe técnico:* ver [decisions/0077](<0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>) e [decisions/0078](<0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>).
