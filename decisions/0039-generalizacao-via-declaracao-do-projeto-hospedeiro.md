# 0039 — Generalização via declaração do projeto hospedeiro

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0039 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* nenhum script deste módulo conhece mais nome de branch,
nome de pasta de módulo, nome de documento, ou nome de arquivo de
instruções de nenhum projeto hospedeiro específico. Todo fato desse
tipo passa a morar numa declaração que o próprio projeto hospedeiro
escreve, dentro do seu arquivo de instruções, em blocos marcados --
lidos por `.claude/hooks/lib/convencao.sh`, nova biblioteca com nove
peças genéricas (branch protegida, artefato com dependência, ponteiro,
último-da-sequência, padrão exigido/proibido, sincronia de estado,
portão de julgamento, pendência resolvida, leitura obrigatória).

## Status

Aceito.

## Contexto

Os scripts deste módulo citavam, direto no código, fatos específicos
de UM projeto hospedeiro: nomes de branch (`develop`/`main`), o nome
do arquivo de instruções (`CLAUDE.md`), o padrão de pasta de módulo
(`modulos/<nome>/docs/...`). Isso funcionava só porque este módulo
nasceu dentro de um único projeto (NEXO) -- mas o próprio `README.md`
já promete, desde a origem, "não é específico de um projeto -- nenhum
arquivo aqui dentro sabe o nome de nenhum projeto que venha a usá-lo".
Um projeto hospedeiro diferente (outro nome de branch de integração,
outra convenção de pasta, ou nenhuma) quebraria esses scripts, ou
exigiria editar o módulo em si pra cada instalação nova.

Alternativas reais consideradas:

- **Variável de ambiente por fato** (ex.: `CONFORMIDADE_BRANCH_INTEGRACAO`) --
  descartada: multiplica variável a cada fato novo, sem lugar único
  pra documentar a declaração inteira de um projeto, e difícil de
  versionar junto do resto da configuração do projeto hospedeiro.
- **Arquivo de configuração próprio deste módulo** (ex.:
  `.claude/conformidade.json`), separado do arquivo de instruções --
  descartada: duplica informação que o projeto hospedeiro já escreve
  em prosa no próprio arquivo de instruções (lista de leitura
  obrigatória, por exemplo), arriscando os dois divergirem.
- **Bloco marcado dentro do próprio arquivo de instruções do projeto
  hospedeiro, localizado por marcador dedicado** -- escolhida: reaproveita
  o mesmo padrão já usado pra leitura obrigatória (decisions/0028) e
  pra localização do módulo em si (decisions/0036), um só lugar por
  projeto hospedeiro, versionado (ou não) junto da decisão de cada um.

## Decisão

`.claude/hooks/lib/convencao.sh` (novo arquivo): nove peças, cada uma
com sua própria gramática de declaração (`artefato: ...`, `padrao:
...`, `branch-protegida: ...`, etc.), lidas do bloco marcado
correspondente dentro do arquivo de instruções do projeto hospedeiro
(localizado via `instructions_file_path`, que lê
`.claude/instrucoes-caminho` -- generalização do mesmo marcador já
usado pra localizar este módulo, decisions/0036).

Todo script que antes citava `develop`/`main`/`CLAUDE.md`/`modulos/`
direto (`pre_git_rules.sh`, `pre_edit_safety.sh`, `stop_fact_check.sh`,
`pre_commit_hygiene.sh`, `worktree_create_setup.sh`,
`post_enterworktree_fix.sh`, `session_start_import_check.sh`,
`statusline.sh`) passa a resolver esses fatos via `lib/convencao.sh`.
Sem a declaração correspondente no projeto hospedeiro, o mecanismo
correspondente simplesmente não aciona nada (falha fechada em
segurança, aberta em funcionalidade -- nunca bloqueia por engano um
projeto que não declarou nada).

Os dois gatilhos nativos do git que também citavam branch fixa
(`scripts/hooks/pre-push`, `scripts/hooks/pre-rebase` -- rodam fora do
Claude Code, só pelo próprio git) passam a descobrir a raiz do projeto
hospedeiro via `git rev-parse --show-toplevel` (mecanismo do próprio
git, não depende de nenhuma ferramenta de IA rodando) e chamar
`branch_e_protegida`, igual ao resto -- `HOST_PROJECT_DIR` aceita ser
definida por quem chama antes de `lib/common.sh` ser carregado
(`HOST_PROJECT_DIR="${HOST_PROJECT_DIR:-$CLAUDE_PROJECT_DIR}"`),
assim os dois caminhos (Claude Code, e hook nativo do git sem IA
nenhuma rodando) convivem sem duplicar a função.

## Consequências

- `bash -n` sem erro em todos os scripts tocados.
- Projeto hospedeiro de origem (NEXO) migrado pra declaração via
  `.claude/regras-locais.md`, apontado por
  `.claude/instrucoes-caminho` -- mesmo comportamento de antes,
  confirmado por leitura de código (branch de integração `develop`,
  branch estável `main`, convenção `modulos/{escopo}/docs/...`, etc.,
  todos agora vindos da declaração, não mais fixos no código).
- Teste ao vivo de ponta a ponta, numa sessão nova, com o projeto
  hospedeiro de origem -- ainda pendente, ver `tasks.md`.
- Instalação num SEGUNDO projeto hospedeiro, com convenção diferente
  (outro nome de branch de integração, sem pasta `modulos/`) -- ainda
  não testada de verdade, só validada por leitura de código; ver
  `tasks.md`.
