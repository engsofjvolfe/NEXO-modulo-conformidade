# Architecture — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Architecture |
| Versão | 0.16.0 |
| Data | 21-12-2026 |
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
  Alternativa sem cópia: o projeto hospedeiro aponta o próprio
  `settings.json` direto pra `.claude/hooks/` desta pasta e não liga
  `session_start_sync_modulo.sh` -- do lado dele ficam só configuração
  local (marcador, declaração, `settings.json`). Este
  `.claude/settings.json` é só o modelo: liga os ganchos do módulo,
  sem permissões nem ganchos de julgamento (os dois são configuração
  de cada projeto -- ver
  [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>)).
- `.claude/hooks/*.sh` -- um script por responsabilidade, exceto os
  eventos `PreToolUse`/`PostToolUse` (ver os dois despachantes abaixo,
  únicos arquivos destes dois eventos ligados em
  `.claude/settings.json` -- ver
  [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>)):
  `user_prompt_submit.sh` (`AUTORIZO-TRAVA`, a exceção própria e mais
  estreita `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA` mais as frases
  declaradas em `frase-sobrescrever:`, e as frases de confirmação dos
  portões declarados -- ver
  [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>)),
  `session_start_reminder_compact.sh` (aviso pós-compactação: reler o
  arquivo de instruções, branches protegidas e os lembretes declarados,
  peça 11),
  `session_start_reset.sh`
  (arquiva os diários da sessão anterior e reinicia a ficha/síntese,
  sempre no início de toda sessão), `session_start_sync_modulo.sh`
  (copia `.claude/settings.json` e o restante do que não pode ser
  atalho de pasta -- ver acima -- deste módulo por cima do projeto
  hospedeiro quando os dois divergem),
  `session_start_import_check.sh`
  (confere, no início da sessão, se cada documento da lista de leitura
  obrigatória declarada existe de verdade),
  `stop_fact_check.sh` (fatos de worktree e base de PR),
  `stop_padroes_resposta.sh` (padrões declarados sobre a resposta
  final -- emoji, entrega com repositório limpo, o que o projeto
  declarar), `worktree_remove_cleanup.sh` (roda o declarado em
  `worktree: antes-de-remover`), `statusline.sh`,
  `worktree_create_setup.sh` (liga pastas locais numa worktree nova,
  no próprio evento de criação -- ver
  [decisions/0032](<../decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md>)).
- `.claude/hooks/dispatch_pretooluse.sh` -- único arquivo do módulo
  ligado ao evento `PreToolUse` (matcher `"*"`). Ganchos de julgamento
  (`"type": "agent"`) e bloqueio de ferramenta específica, quando
  existem, são configuração do projeto, ligados do lado dele -- ver
  [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>).
  Cobre, em seções isoladas por subshell: leitura manual obrigatória
  (e a pergunta ao ler artefato `fluxo=sim`), padrões declarados sobre
  comando de terminal (por formato de chamada -- qualquer ferramenta
  com `tool_input.command`; bloqueia ou pergunta, conforme a
  declaração), segurança de edição (`Write`/`Edit`, peças 2 a 7 e 10,
  incluindo `depende-de-escrita=` e citação que exige leitura),
  higiene de commit (inclui arquivo que exige companheiro), regras de
  git/gh (inclui os dois pontos que só aceitam
  `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA`, nunca `AUTORIZO-TRAVA` --
  reescrever histórico ou commitar direto numa branch protegida),
  revisão de PR (confere se `/revisar-pr` está em dia -- ver
  [decisions/0031](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>)),
  descrição de PR (confere se o corpo segue o modelo oficial -- ver
  [decisions/0022](<../decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>)),
  e checagem antes de rodar um comando declarado (artefato `comando=`
  com `depende-de=` -- ver
  [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>)).
  Toda leitura do dado de entrada passa pelos tradutores `hook_*` de
  `lib/common.sh` --
  [decisions/0058](<../decisions/0058-isolamento-do-formato-de-entrada-da-ferramenta-hospedeira.md>).
- `.claude/hooks/dispatch_posttooluse.sh` -- único arquivo ligado ao
  evento `PostToolUse` (matcher `"*"`). Cobre, em seções isoladas por
  subshell: rastro de edição (`Write`/`Edit`), rastro de leitura
  (`Read`), log de comando declarado e lembrete de pós-merge declarado
  (`Bash`, cada um com o próprio auto-portão).
- `.claude/hooks/lib/common.sh` -- funções compartilhadas (tradutores
  `hook_*` do formato de entrada, `HOST_PROJECT_DIR`, `AUTORIZO-TRAVA`, normalização de caminho, detecção
  de emoji e de esquema impuro, e a ficha/síntese: um resumo compacto
  do estado atual da sessão -- "isto já foi lido/editado, há quantas
  ações" -- mantido incrementalmente, pra checagens não precisarem
  reler o diário completo a cada chamada; o diário completo continua
  existindo do lado, como prova bruta).
- `.claude/hooks/lib/convencao.sh` -- onze peças genéricas de
  convenção de projeto: descoberta do arquivo de instruções do
  projeto hospedeiro (sem adivinhar nome de arquivo), artefato com
  template de caminho e dependência de leitura (`depende-de=`) ou de
  escrita de verdade (`depende-de-escrita=` -- exige o pai ter sido
  editado nesta sessão, não só lido, ver
  [decisions/0055](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>)),
  ponteiro-só-aponta, último-da-sequência de um escopo, padrão exigido
  ou proibido num recorte de texto, sincronia de estado entre dois
  artefatos, portão de julgamento com pergunta e frase de confirmação
  livres, branch protegida por papel (com frase extra e regras de
  fluxo de git opcionais), pendência resolvida que vira ponteiro,
  pasta de trabalho separada, e lembretes. Cada leitor só pega as
  linhas da própria etiqueta dentro do bloco. Toda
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
  nos dois -- achados pelo marcador `.claude/conformidade-caminho`
  antes de uma cópia dentro do projeto --, só pra checar branch
  protegida (peça 8) -- sem chamar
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
- `decisions/` — uma ADR por escolha real entre
  alternativas feita neste módulo (matcher de gancho, forma de
  comparar caminho, heurística de detecção, onde uma checagem nova
  entra). Pendência de formalizar, aqui, decisões estruturais já
  tomadas antes deste módulo existir como módulo — ver
  [`tasks.md`](tasks.md).
- `.claude/agents/` -- um assistente por assunto que depende de
  julgamento, chamado manualmente (ver
  [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>)):
  `revisor-referencias-cruzadas.md`, `revisor-testes.md`,
  `revisor-visao-de-conjunto.md`, `revisor-valores-fixos.md` -- o que
  cada um olha está descrito no próprio arquivo dele, fonte única.
  `fiscal-claude-md.md`, já existente antes desta rodada, cobre outro
  papel (retrato do meio de uma tarefa, não revisão de PR).
  `revisor-referencias-cruzadas.md` cobre
  dois alcances, no mesmo arquivo de agente (nunca dois arquivos que
  podem divergir -- ver decisions/0057, nota de acompanhamento):
  "repositório inteiro" (uso original, pelo `/revisar-pr`, contra
  referência faltando entre módulos) e "módulo atual" (chamado direto,
  contra duplicação de conteúdo dentro do MESMO escopo). Todos os
  cinco descobrem a convenção declarada do projeto hospedeiro via
  `lib/convencao.sh` (Bash, achada pelo marcador de instalação) em vez
  de nome fixo -- a branch de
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
| 0.16.0 | 21-12-2026 | Junção das duas versões paralelas: sem `stop_auditor_final_check.sh` nem `auditor-final.md`; `stop_emoji_check.sh` vira `stop_padroes_resposta.sh`; `session_start_reminder_compact.sh` acrescentado; modelo de `settings.json` sem permissões nem ganchos de julgamento; `lib/convencao.sh` com onze peças; biblioteca achada pelo marcador de instalação; tradutores `hook_*` em toda leitura de entrada. | Resolução de [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>) e [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) |
