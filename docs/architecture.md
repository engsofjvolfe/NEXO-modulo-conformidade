# Architecture — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Architecture |
| Versão | 0.15.0 |
| Data | 19-12-2026 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Descreve como o módulo é construído por dentro — layout de arquivos,
> pacote, fronteiras, fluxo de dados técnico. É o "como" que corresponde
> ao "o quê" do `concept.md`; lido logo em seguida, quando existir.
>
> Implementação de código deriva sempre daqui e do contrato em
> `schemas/` — nunca o contrário. Este módulo não tem `schemas/`: a
> fronteira de dado real que ele consome (o JSON que o Claude Code
> entrega a cada gancho -- `tool_name`, `tool_input`, `cwd`, etc.) é
> definida pela documentação oficial do Claude Code, não por este
> projeto -- não há contrato pra gerar aqui.
>
> Cada seção segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> resumo simples primeiro, detalhe técnico depois.

## Índice
- [Layout](#layout)
- [Controle de versão](#controle-de-versão)

## Layout

*Em resumo:* cada gancho é o próprio documento de si mesmo -- o
comentário no topo de cada arquivo explica o que ele faz e qual regra
do `CLAUDE.md` aplica. Nenhum índice à parte, dentro deste módulo,
repete essa relação -- um projeto hospedeiro pode manter o próprio
checklist, do lado de fora (ver
[`COMO-USAR.md`, Prática recomendada](<../COMO-USAR.md#prática-recomendada-fora-do-que-o-módulo-checa-sozinho>)).

*Em detalhe técnico:*

- `.claude/settings.json` -- liga cada gancho a um evento do Claude
  Code (`UserPromptSubmit`, `SessionStart`, `PreToolUse`,
  `PostToolUse`, `WorktreeRemove`, `Stop`). Este arquivo, junto de
  `.claude/hooks/`, `.claude/agents/`, `.claude/skills/revisar-pr`,
  `.github/pull_request_template.md`, `.vale.ini`/`.vale/styles` e
  `scripts/`, é cópia física separada entre este projeto e o projeto
  hospedeiro -- `.claude/hooks`/`.claude/agents` já foram atalho de
  pasta (mesmo conteúdo físico dos dois lados), trocado de volta pra
  cópia simples por não funcionar em qualquer sistema operacional (ver
  [decisions/0038](<../decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>),
  que substitui
  [decisions/0025](<../decisions/0025-atalho-de-pasta-liga-hooks-e-agents-da-raiz-ao-clone.md>)) --
  toda cópia é sincronizada automaticamente por
  `session_start_sync_modulo.sh` a cada início de sessão, nunca à mão
  -- ver
  [decisions/0034](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>).
  `dispatch_pretooluse.sh` (seção 1) libera a leitura do `CLAUDE.md` e
  da transcrição da sessão sempre, mesmo com leitura obrigatória
  pendente -- ver
  [decisions/0035](<../decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md>).
  A localização onde este projeto foi copiado, dentro do projeto
  hospedeiro, é livre (nenhum caminho fixo exigido) -- gravada por
  `scripts/instalar.sh` em `.claude/conformidade-caminho`, arquivo que
  `session_start_sync_modulo.sh` lê pra saber de onde sincronizar -- ver
  [decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>).
- `.claude/hooks/*.sh` -- um script por responsabilidade, exceto os
  eventos `PreToolUse`/`PostToolUse` (ver os dois despachantes abaixo,
  únicos arquivos destes dois eventos ligados em
  `.claude/settings.json` -- ver
  [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>)):
  `user_prompt_submit.sh` (`AUTORIZO-TRAVA`, e a exceção própria e mais
  estreita `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN` -- ver
  [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>)),
  `session_start_reset.sh`
  (arquiva os diários da sessão anterior e reinicia a ficha/síntese,
  sempre no início de toda sessão), `session_start_sync_modulo.sh`
  (copia `.claude/settings.json` e o restante do que não pode ser
  atalho de pasta -- ver acima -- deste módulo por cima do projeto
  hospedeiro quando os dois divergem),
  `session_start_import_check.sh`
  (confere se os dezesseis documentos de importação automática do
  `CLAUDE.md` existem de verdade),
  `stop_fact_check.sh`, `worktree_remove_cleanup.sh`, `statusline.sh`,
  `worktree_create_setup.sh` (liga pastas locais numa worktree nova,
  no próprio evento de criação -- ver
  [decisions/0032](<../decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md>)).
- `.claude/hooks/dispatch_pretooluse.sh` -- único arquivo ligado ao
  evento `PreToolUse` (matcher `"*"`, exceto só o bloco
  `AskUserQuestion`, que nega sempre, sem lógica própria). Bloco
  `Write|Edit` deixou de ter gancho nativo `agent` separado --
  nenhum gancho nativo `"type": "agent"` sobra no módulo, ver
  [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>).
  Cobre, em seções isoladas por subshell: leitura manual obrigatória,
  guarda de busca ampla genérica (por formato de chamada -- qualquer
  ferramenta com `tool_input.command`, não por nome de ferramenta),
  segurança de edição (`Write`/`Edit`, peças 2 a 7, incluindo
  `depende-de-escrita=` e conteúdo repetido entre documentos do mesmo
  escopo -- os dois exigem prova fresca de verificação mecânica ou de
  subagente real, nunca gancho nativo), higiene de commit, regras de
  git/gh (inclui os dois pontos que só aceitam
  `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA`, nunca `AUTORIZO-TRAVA` --
  reescrever histórico ou commitar direto numa branch protegida),
  revisão de PR (confere se `/revisar-pr` está em dia -- ver
  [decisions/0031](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>)),
  descrição de PR (confere se o corpo segue o modelo oficial -- ver
  [decisions/0022](<../decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>)),
  e checagem de preview (documentação antes do teste no preview,
  substitui gancho `agent` removido -- ver
  [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>)).
- `.claude/hooks/stop_auditor_final_check.sh` -- único gancho `agent`
  restante que o módulo ainda precisava foi convertido pra script
  comum: confere se existe registro fresco, gravado só pelo subagente
  `auditor-final`, mais novo que a última edição da sessão -- sem isso,
  bloqueia e instrui a chamar o subagente (ferramenta Agent comum,
  nunca gancho nativo) -- ver decisions/0057.
- `.claude/hooks/dispatch_posttooluse.sh` -- único arquivo ligado ao
  evento `PostToolUse` (matcher `"*"`). Cobre, em seções isoladas por
  subshell: rastro de edição (`Write`/`Edit`), rastro de leitura
  (`Read`), log de preview e lembrete de pós-merge (`Bash`, cada um
  com o próprio auto-portão).
- `.claude/hooks/lib/common.sh` -- funções compartilhadas (leitura do
  JSON de entrada, `AUTORIZO-TRAVA`, normalização de caminho, detecção
  de emoji e de esquema impuro, e a ficha/síntese: um resumo compacto
  do estado atual da sessão -- "isto já foi lido/editado, há quantas
  ações" -- mantido incrementalmente, pra checagens não precisarem
  reler o diário completo a cada chamada; o diário completo continua
  existindo do lado, como prova bruta).
- `.claude/hooks/lib/convencao.sh` -- nove peças genéricas de
  convenção de projeto: descoberta do arquivo de instruções do
  projeto hospedeiro (sem adivinhar nome de arquivo), artefato com
  template de caminho e dependência de leitura (`depende-de=`) ou de
  escrita de verdade (`depende-de-escrita=` -- exige o pai ter sido
  editado nesta sessão, não só lido, ver
  [decisions/0055](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>)),
  ponteiro-só-aponta, último-da-sequência de um escopo, padrão exigido
  ou proibido num recorte de texto, sincronia de estado entre dois
  artefatos, portão de julgamento com pergunta e frase de confirmação
  livres, branch protegida por papel, e pendência resolvida que vira
  ponteiro. Toda
  declaração mora no arquivo de instruções do projeto hospedeiro
  (localizado por `instructions_file_path`), dentro de um bloco
  marcado por par de comentário HTML -- um bloco por peça; o módulo
  nunca conhece nome de pasta, documento, quantidade, ordem, frase ou
  branch de projeto algum. Consumido por `dispatch_pretooluse.sh`,
  `dispatch_posttooluse.sh`, `user_prompt_submit.sh`,
  `statusline.sh`, `stop_fact_check.sh`, `worktree_create_setup.sh` e
  `post_enterworktree_fix.sh` -- todo script que chama qualquer
  função deste arquivo dá `source` nos dois (`lib/common.sh` e
  `lib/convencao.sh`). `scripts/hooks/pre-push` e `pre-rebase`
  (hooks nativos do git, fora do Claude Code) também dão `source`
  nos dois, só pra checar branch protegida (peça 8) -- sem chamar
  `read_input`/`field`, que dependem de `jq` e de entrada JSON que
  esses dois hooks nativos nunca recebem. `scripts/hooks/commit-msg`
  lê a mesma declaração de peça 5 (`padrao:`) com parser próprio, em
  POSIX/bash puro, sem dar `source` nos dois arquivos acima (dependem
  de `jq`, que
  este hook nativo do git não garante disponível). Sintaxe completa de
  cada peça e o mapeamento item a item com o código anterior: ver
  `COMO-USAR.md` e [decisions/0039](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>)
  a [decisions/0049](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>).
- `scripts/hooks/` -- hooks nativos do git (`commit-msg`, `pre-push`,
  `pre-rebase`, ao lado do `pre-commit` já existente antes deste
  sistema) -- rodam pra qualquer ferramenta, não só o Claude Code.
- `scripts/instalar.sh` -- instalação completa num projeto hospedeiro
  novo, um comando só: copia `.claude/hooks`, `.claude/agents` e o
  restante (ver `.claude/settings.json` acima), liga os vigias nativos
  do git -- ver
  [decisions/0034](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>).
  `scripts/instalar-hooks.sh` faz só a última parte (`core.hooksPath`),
  mantido à parte pra religar sozinho, sem repetir o resto, se algum
  dia só isso precisar rodar de novo.
- `.github/pull_request_template.md`, `.vale.ini`/`.vale/` -- camadas
  auxiliares (estrutura de PR, estilo de prosa opcional).
- `modulos/conformidade/decisions/` — uma ADR por escolha real entre
  alternativas feita neste módulo (matcher de gancho, forma de
  comparar caminho, heurística de detecção, onde uma checagem nova
  entra). Pendência de formalizar, aqui, decisões estruturais já
  tomadas antes deste módulo existir como módulo — ver
  [`tasks.md`](tasks.md).
- `.claude/agents/` -- um assistente por assunto que depende de
  julgamento, chamado manualmente ou por um gancho `command` que exige
  prova fresca de execução (ver
  [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>)
  e
  [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>)):
  `revisor-referencias-cruzadas.md`, `revisor-testes.md`,
  `revisor-visao-de-conjunto.md`, `revisor-valores-fixos.md` -- o que
  cada um olha está descrito no próprio arquivo dele, fonte única.
  `fiscal-claude-md.md`, já existente antes desta rodada, cobre outro
  papel (retrato do meio de uma tarefa, não revisão de PR).
  `auditor-final.md` (chamado por `stop_auditor_final_check.sh` quando
  falta prova fresca) relê o arquivo de instruções do projeto do zero,
  lendo o transcript em pedaços quando ele for grande demais pra uma
  chamada só de Read. `revisor-referencias-cruzadas.md` passa a cobrir
  dois alcances, no mesmo arquivo de agente (nunca dois arquivos que
  podem divergir -- ver decisions/0057, nota de acompanhamento):
  "repositório inteiro" (uso original, pelo `/revisar-pr`, contra
  referência faltando entre módulos) e "módulo atual" (chamado por
  `dispatch_pretooluse.sh` quando falta prova fresca pro escopo
  editado, contra duplicação de conteúdo dentro do MESMO escopo).
  Todos os seis,
  descobrem a convenção declarada do projeto hospedeiro via
  `lib/convencao.sh` (Bash) em vez de nome fixo -- a branch de
  integração usada nos quatro revisores de PR é resolvida por
  `git symbolic-ref --short refs/remotes/origin/HEAD`, nunca assumida
  -- ver decisions/0051.
- `.claude/skills/revisar-pr/` -- comando que chama os quatro
  revisores acima de uma vez, em paralelo. Cada um também pode ser
  chamado sozinho, pelo nome, numa conversa normal.

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 27-08-2026 | Criação inicial -- aponta pro layout já descrito em `MANUAL.md`, acrescenta só a pasta `decisions/` própria do módulo. | Criação inicial do módulo |
| 0.2.0 | 28-08-2026 | Layout reescrito direto (sem apontar pras seções antigas de MANUAL.md, que virou um índice por faixa de linha do CLAUDE.md, não mais numerado por seção) -- lista completa dos arquivos reais, incluindo session_start_import_check.sh, novo nesta rodada. | Segunda rodada de correção do sistema de conformidade |
| 0.4.0 | 28-08-2026 | Acrescentado `pre_preview_check.sh` à lista de arquivos. | Resolução de [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>) |
| 0.5.0 | 29-08-2026 | Acrescentados os quatro revisores de PR (`.claude/agents/`) e o comando que os chama juntos (`.claude/skills/revisar-pr/`). | Resolução de [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>) |
| 0.6.0 | 04-09-2026 | Acrescentado `pre_pr_description_check.sh`; nota sobre dois ganchos existentes (`pre_pr_review_check.sh`, `worktree_create_setup.sh`) ainda fora desta lista. | Resolução de [decisions/0022](<../decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>) |
| 0.7.0 | 09-09-2026 | Acrescentados `pre_pr_review_check.sh` e `worktree_create_setup.sh` à lista, cada um com ADR retroativa própria. | Resolução de [decisions/0031](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>) e [decisions/0032](<../decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md>) |
| 0.8.0 | 10-09-2026 | Acrescentados `session_start_sync_modulo.sh` e `scripts/instalar.sh` à lista; nota sobre `.claude/settings.json`, `.claude/skills/revisar-pr`, `.github/pull_request_template.md`, `.vale.ini`/`.vale/styles` e `scripts/` serem cópia física separada (não atalho de pasta) sincronizada automaticamente; nota sobre a isenção de leitura obrigatória pro `CLAUDE.md`/transcrição em `pre_mandatory_reading_guard.sh`. | Resolução de [decisions/0034](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>) e [decisions/0035](<../decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md>) |
| 0.9.0 | 10-09-2026 | Nota sobre a localização de instalação ser livre, sem caminho fixo, gravada em `.claude/conformidade-caminho`. | Resolução de [decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>) |
| 0.10.0 | 18-12-2026 | `.claude/hooks`/`.claude/agents` deixam de ser atalho de pasta, passam a cópia simples (ver decisions/0038, que substitui decisions/0025); `scripts/instalar.sh` atualizado nesse mesmo sentido; acrescentada a exceção `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN` em `pre_git_rules.sh`/`user_prompt_submit.sh` (decisions/0037). | Resolução de [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>) e [decisions/0038](<../decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>) |
| 0.11.0 | 19-12-2026 | Acrescentado `.claude/hooks/lib/convencao.sh` (sete peças genéricas de convenção de projeto) à lista de arquivos. | Resolução de [decisions/0039](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>) a [decisions/0049](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>) |
| 0.12.0 | 19-12-2026 | Doze scripts por responsabilidade dos eventos `PreToolUse`/`PostToolUse` substituídos por dois despachantes únicos (`dispatch_pretooluse.sh`, `dispatch_posttooluse.sh`); lista de arquivos e "Consumido por" de `lib/convencao.sh` atualizadas. | Resolução de [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>) |
| 0.13.0 | 19-12-2026 | Os quatro ganchos `agent` e os cinco assistentes em `.claude/agents/` passam a descobrir a convenção declarada via `lib/convencao.sh` (Bash) em tempo de execução, em vez de nome de pasta/documento/branch fixo no prompt. | Resolução de [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>) |
| 0.15.0 | 19-12-2026 | Nenhum gancho nativo `"type": "agent"` sobra no módulo -- os dois papéis restantes (auditor final; conteúdo repetido) passam a exigir subagente real, acionado por gancho `command` que confere prova fresca em disco; dois assistentes novos (`auditor-final.md`, `revisor-conteudo-duplicado.md`); dois ganchos de julgamento inúteis removidos (checador geral do `Stop`, termo técnico); peça 2 ganha `depende-de-escrita=`. | Resolução de [decisions/0055](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>) a [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) |
| 0.14.0 | 19-12-2026 | Duas peças novas em `lib/convencao.sh` (branch protegida por papel; pendência resolvida vira ponteiro), nove no total; `statusline.sh`, `stop_fact_check.sh`, `worktree_create_setup.sh`, `post_enterworktree_fix.sh` e os hooks nativos `scripts/hooks/pre-push`/`pre-rebase` passam a consumi-las, em vez de nome de branch fixo. | Resolução de [decisions/0052](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>) a [decisions/0054](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>) |
