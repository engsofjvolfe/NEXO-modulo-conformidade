# Handoff — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Handoff |
| Versão | 0.43.0 |
| Data | 01-01-2027 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Resumo curto de "onde este módulo está" e "o que fazer a seguir" nele.
> Última etapa do fluxo — atualizado depois de qualquer uma das outras
> mudar. Só ponteiro, nunca detalhe, nunca resumo — detalhe de verdade
> mora em `concept.md`, `tasks.md`, `findings.md` ou `decisions/`.
>
> Cada linha segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> link markdown de verdade + uma frase curta, nunca uma descrição do
> que o conteúdo diz.

## Índice
- [Estado atual](#estado-atual)
- [Próximo passo](#próximo-passo)
- [Controle de versão](#controle-de-versão)

## Estado atual

- [concept.md](concept.md) — o que o módulo deve ser e como deve se
  comportar.
- [architecture.md](architecture.md) — como o módulo é construído por
  dentro.
- [decisions/0001-cobertura-do-gancho-de-leitura-obrigatoria.md](<../decisions/0001-cobertura-do-gancho-de-leitura-obrigatoria.md>) —
  gancho de leitura obrigatória passa a cobrir toda ferramenta, não só
  escrita.
- [decisions/0002-comparacao-de-caminho-ignora-maiuscula-e-minuscula.md](<../decisions/0002-comparacao-de-caminho-ignora-maiuscula-e-minuscula.md>) —
  comparação de caminho de worktree corrigida pro Windows.
- [decisions/0003-deteccao-de-esquema-embutido-em-documento.md](<../decisions/0003-deteccao-de-esquema-embutido-em-documento.md>) —
  checagem de esquema puro passa a cobrir esquema embutido em
  documento.
- [decisions/0004-checagem-de-instrucoes-do-usuario-no-gancho-de-stop-existente.md](<../decisions/0004-checagem-de-instrucoes-do-usuario-no-gancho-de-stop-existente.md>) —
  revisor do fim da resposta passa a conferir instrução do usuário não
  atendida.
- [decisions/0005-formalizacao-do-sistema-de-conformidade-como-modulo.md](<../decisions/0005-formalizacao-do-sistema-de-conformidade-como-modulo.md>) —
  por que este sistema virou módulo, com `MANUAL.md` continuando como
  fonte normativa.
- [decisions/0006-read-so-libera-os-seis-documentos-obrigatorios-enquanto-faltar-algum.md](<../decisions/0006-read-so-libera-os-seis-documentos-obrigatorios-enquanto-faltar-algum.md>) —
  brecha da leitura obrigatória (`Read` de qualquer arquivo) fechada.
- [decisions/0007-bloqueio-real-dos-fatos-mecanicos-do-evento-stop.md](<../decisions/0007-bloqueio-real-dos-fatos-mecanicos-do-evento-stop.md>) —
  `stop_fact_check.sh` passa a bloquear de verdade, não só avisar.
- [decisions/0008-formato-de-bloqueio-nos-ganchos-de-julgamento-do-stop.md](<../decisions/0008-formato-de-bloqueio-nos-ganchos-de-julgamento-do-stop.md>) —
  formato de bloqueio dos ganchos de julgamento do `Stop` trocado, com
  limite reconhecido.
- [decisions/0009-revisor-de-commit-confere-conteudo-no-documento-certo.md](<../decisions/0009-revisor-de-commit-confere-conteudo-no-documento-certo.md>) —
  revisor de commit passa a conferir se cada conteúdo foi pro
  documento certo.
- [decisions/0010-guarda-de-busca-ampla-generica-por-formato-nao-por-nome-de-ferramenta.md](<../decisions/0010-guarda-de-busca-ampla-generica-por-formato-nao-por-nome-de-ferramenta.md>) —
  guarda de busca ampla trocada de "um gancho por nome de ferramenta"
  pra "um gancho só, reconhecendo o formato da chamada".
- [decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md](<../decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md>) —
  cada gancho que usa `if` sobre o matcher `Bash` confirma o próprio
  padrão de novo, sem depender só do `if`.
- [decisions/0012-ficha-sintese-substitui-releitura-do-diario-a-cada-checagem.md](<../decisions/0012-ficha-sintese-substitui-releitura-do-diario-a-cada-checagem.md>) —
  ficha compacta (estado atual, por ação) substitui a releitura do
  diário inteiro a cada checagem; diário continua existindo, intacto,
  do lado; reinicia a cada sessão nova.
- [decisions/0013-frescor-uniforme-de-leitura-substitui-permanencia.md](<../decisions/0013-frescor-uniforme-de-leitura-substitui-permanencia.md>) —
  leitura permanente dos seis documentos manuais trocada por frescor
  uniforme (mesma janela já usada em citação de documento).
- Seis checagens que só rodavam no commit movidas pro momento da
  própria edição (ordem completa, `handoff.md` por último, módulo
  novo, `tasks.md` vazio, ADR de escolha real, tom impessoal); toda
  checagem de julgamento que bloqueia agora devolve uma frase curta
  visível direto pra quem está lendo, não só pro Claude.
- Quatro checagens que só existiam no momento do commit
  (`pre_commit_hygiene.sh`) -- emoji, pureza de esquema, linha de
  Licença em tabela de cabeçalho, "antes e depois" em documento nunca
  versionado -- movidas também pro momento da própria edição
  (`pre_edit_safety.sh`, itens 9 a 12), mesmo padrão já aplicado antes
  a outras seis regras. O gancho `agent` de edição (`Write|Edit`) ganha
  um terceiro julgamento (C): conteúdo duplicado entre documentos do
  mesmo módulo, quando deveria ser só ponteiro -- ver nota de
  acompanhamento em
  [decisions/0009](<../decisions/0009-revisor-de-commit-confere-conteudo-no-documento-certo.md>).
- Bloqueio real dos ganchos de conformidade corrigido -- ver
  [findings.md](findings.md) e
  [decisions/0013](<../decisions/0013-frescor-uniforme-de-leitura-substitui-permanencia.md>)
  pro detalhe completo; gancho `agent` de edição ganha um quarto
  julgamento (D), sobre qual arquivo de `schemas/` é o relevante.
- Formato de resposta corrigido em todo gancho decidido por IA (seis
  do tipo `agent`, um do tipo `prompt`) -- estava no formato de um
  gancho comum, nunca reconhecido pra esse tipo. Dois desses ganchos
  (revisão de commit, revisão de início do teste no preview) removidos
  por completo, substituídos por script comum; os outros quatro
  (revisão de edição, duas checagens do fim da resposta, idioma/emoji)
  mantidos, só com o formato corrigido. Mecanismo de confirmação
  textual generalizado (tabela, não mais um par arquivo/função por
  ponto). Ver
  [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>).
- [findings.md](findings.md) — achados confirmados até agora.
- [analysis.md](analysis.md) — registro de como cada investigação
  deste módulo foi feita.
- [pitfalls.md](pitfalls.md) — armadilhas de ferramenta já encontradas.
- [decisions/0015-sessionstart-nao-reseta-mais-a-ficha-no-evento-resume-e-janela-de-frescor-maior.md](<../decisions/0015-sessionstart-nao-reseta-mais-a-ficha-no-evento-resume-e-janela-de-frescor-maior.md>) —
  evento `resume` do `SessionStart` não apaga mais a ficha; janela de
  frescor da leitura obrigatória alongada.
- [decisions/0016-autorizo-trava-rejeita-reticencias-sem-motivo-real.md](<../decisions/0016-autorizo-trava-rejeita-reticencias-sem-motivo-real.md>) —
  `AUTORIZO-TRAVA` rejeita reticências sem motivo real, mesma família
  do achado do placeholder `<motivo>`.
- [decisions/0017-comandos-git-gh-isentos-da-leitura-manual-obrigatoria.md](<../decisions/0017-comandos-git-gh-isentos-da-leitura-manual-obrigatoria.md>) —
  comandos `git`/`gh` isentos da leitura manual obrigatória.
- [decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md](<../decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md>) —
  frases de confirmação toleram vírgula opcional.
- [decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) —
  `scripts/hooks/pre-commit` passa a detectar versão subida em
  documento só com tabela de changelog, sem tabela de cabeçalho.
- [decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>) —
  revisão de PR por quatro assistentes chamados manualmente, um por
  assunto sem checagem automática.
- [decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>) —
  worktree nova passa a enxergar `.claude/agents`, `.claude/hooks` e
  `modulos/conformidade` sozinha, por atalho de pasta.
- [decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md](<../decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>) —
  corpo do PR passa a ser conferido contra o modelo oficial antes da
  abertura.
- [decisions/0023-frescor-por-tokens-estimados-substitui-janela-por-numero-de-acoes.md](<../decisions/0023-frescor-por-tokens-estimados-substitui-janela-por-numero-de-acoes.md>) —
  frescor de leitura passa a ser medido por tokens estimados de
  conversa, uma única medida pra qualquer arquivo, em vez de contagem
  de ações.
- [decisions/0024-nega-comandos-de-bash-que-mostram-conteudo-de-arquivo.md](<../decisions/0024-nega-comandos-de-bash-que-mostram-conteudo-de-arquivo.md>) —
  comandos de Bash que mostram conteúdo de arquivo, contornando o
  rastreio de leitura, negados na permissão do Claude Code.
- [decisions/0025-atalho-de-pasta-liga-hooks-e-agents-da-raiz-ao-clone.md](<../decisions/0025-atalho-de-pasta-liga-hooks-e-agents-da-raiz-ao-clone.md>) —
  `.claude/hooks` e `.claude/agents` da raiz do projeto hospedeiro
  viram atalho de pasta pro clone deste módulo, fechando a duplicação.
- [decisions/0026-checagem-de-emoji-no-fim-da-resposta-vira-fato-mecanico.md](<../decisions/0026-checagem-de-emoji-no-fim-da-resposta-vira-fato-mecanico.md>) —
  checagem de emoji no fim da resposta separada num script comum, sem
  IA; gancho de julgamento restante fica só com o termo técnico.
- [decisions/0027-leitura-obrigatoria-ignora-ferramenta-sem-alvo-de-arquivo.md](<../decisions/0027-leitura-obrigatoria-ignora-ferramenta-sem-alvo-de-arquivo.md>) —
  leitura obrigatória para de barrar ferramenta sem nenhum caminho de
  arquivo associado.
- [decisions/0028-lista-de-leitura-obrigatoria-lida-do-arquivo-de-instrucoes.md](<../decisions/0028-lista-de-leitura-obrigatoria-lida-do-arquivo-de-instrucoes.md>) —
  lista de leitura obrigatória passa a ser lida do arquivo de
  instruções do projeto hospedeiro, nunca escrita no código do módulo.
- [decisions/0029-caminho-de-worktree-a-ligar-reaproveita-ferramenta-interna.md](<../decisions/0029-caminho-de-worktree-a-ligar-reaproveita-ferramenta-interna.md>) —
  caminho de worktree a ligar deixa de ser lista fixa, passa a
  reaproveitar a mesma lista de ferramenta interna já lida do
  `.gitignore`.
- [decisions/0030-ganchos-de-ia-usam-read-em-vez-de-cat-pra-checar-autorizacao.md](<../decisions/0030-ganchos-de-ia-usam-read-em-vez-de-cat-pra-checar-autorizacao.md>) —
  os três pontos que usam uma segunda inteligência artificial passam a
  checar `AUTORIZO-TRAVA` com a ferramenta Read, nunca `cat` (negado
  desde decisions/0024).
- [`COMO-USAR.md`](<../COMO-USAR.md>) — guia novo de instalação em
  outro projeto; `README.md` deixa de tratar o projeto onde este
  módulo nasceu como se fosse o único que pode usá-lo.
- [decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>) —
  ADR retroativa: revisão de PR desatualizada é fato mecânico, sem
  segunda inteligência artificial envolvida.
- [decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md](<../decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md>) —
  ADR retroativa: worktree nova liga pastas locais por atalho no
  próprio evento nativo de criação.
- [decisions/0033-bloqueio-que-so-a-pessoa-resolve-pergunta-uma-vez-so.md](<../decisions/0033-bloqueio-que-so-a-pessoa-resolve-pergunta-uma-vez-so.md>) —
  bloqueio do evento `Stop` que só a pessoa resolve passa a perguntar
  uma vez só.
- [decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>) —
  instalação vira um comando único (`scripts/instalar.sh`).
- [decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md](<../decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md>) —
  leitura do `CLAUDE.md` e da transcrição da sessão livre sempre.
- `MANUAL.md` mora só na raiz do projeto hospedeiro (ver
  [`COMO-USAR.md`](<../COMO-USAR.md>)).
- [decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>) —
  localização de instalação livre, gravada em
  `.claude/conformidade-caminho`.
- [README.md](<../README.md>), [CONVENCOES.md](<../CONVENCOES.md>) —
  não citam o nome do projeto hospedeiro.
- [decisions/0037-excecao-para-sobrescrever-develop-ou-main.md](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>) —
  exceção própria (`AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN`) pros dois
  pontos de `pre_git_rules.sh` que nunca aceitaram `AUTORIZO-TRAVA`.
- [decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md](<../decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>) —
  `.claude/hooks`/`.claude/agents` voltam a ser cópia simples, nunca
  mais atalho de pasta.
- `ganchos/lib/convencao.sh` (novo) — sete peças genéricas de
  convenção de projeto, ver
  [decisions/0039](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>)
  a
  [decisions/0049](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>),
  e a sintaxe de cada peça em [`COMO-USAR.md`](<../COMO-USAR.md>).
- [decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>) —
  marcador dedicado substitui adivinhação de nome pro arquivo de
  instruções do projeto hospedeiro.
- [decisions/0040-motor-de-artefatos-com-template-de-caminho-e-dependencia.md](<../decisions/0040-motor-de-artefatos-com-template-de-caminho-e-dependencia.md>) —
  cascata fixa concept→architecture→schemas→código vira artefato
  declarável, com template de caminho e `depende-de=`.
- [decisions/0041-comando-vira-artefato-sem-escopo-fecha-auto-portao-do-preview.md](<../decisions/0041-comando-vira-artefato-sem-escopo-fecha-auto-portao-do-preview.md>) —
  comando de teste isolado vira artefato sem escopo, fechando o
  auto-portão que faltava em `post_preview_track.sh`.
- [decisions/0042-ponteiro-so-aponta-declaravel-com-estrita-opcional.md](<../decisions/0042-ponteiro-so-aponta-declaravel-com-estrita-opcional.md>) —
  `so-ponteiro=sim` generaliza a regra "handoff.md só aponta".
- [decisions/0043-ultimo-do-escopo-generaliza-handoff-sempre-por-ultimo.md](<../decisions/0043-ultimo-do-escopo-generaliza-handoff-sempre-por-ultimo.md>) —
  `ultimo-do-escopo=sim` generaliza "handoff.md é sempre o último".
- [decisions/0044-padrao-exigido-ou-proibido-substitui-listas-fixas.md](<../decisions/0044-padrao-exigido-ou-proibido-substitui-listas-fixas.md>) —
  trailer/esquema/licença/narrativa viram uma única declaração
  (`padrao:`), lida nos dois momentos (edição, commit) pela mesma
  função.
- [decisions/0045-sincronia-de-estado-generaliza-tasks-e-modulos-readme.md](<../decisions/0045-sincronia-de-estado-generaliza-tasks-e-modulos-readme.md>) —
  `sincronia:` generaliza as duas sincronias hoje hardcoded
  (módulo novo, pendência raiz).
- [decisions/0046-portao-de-julgamento-declaravel-substitui-tabela-fixa-de-confirmacao.md](<../decisions/0046-portao-de-julgamento-declaravel-substitui-tabela-fixa-de-confirmacao.md>) —
  `portao:` e a generalização de `CONFIRMATION_PHRASES` em
  `user_prompt_submit.sh`.
- [decisions/0047-esquema-puro-e-padrao-proibido-nao-propriedade-nova.md](<../decisions/0047-esquema-puro-e-padrao-proibido-nao-propriedade-nova.md>) —
  pureza de esquema é declaração de `padrao:`, não propriedade nova do
  artefato.
- [decisions/0048-antes-e-depois-fica-fora-desta-rodada.md](<../decisions/0048-antes-e-depois-fica-fora-desta-rodada.md>) —
  checagem de histórico de versionamento fica fora desta rodada, sem
  mudança.
- [decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>) —
  `scripts/hooks/commit-msg` lê a mesma declaração de `padrao:`, com
  parser POSIX próprio (substituído por decisions/0076).
- [findings.md](findings.md) — achado novo: chave de frescor por
  `basename` vazava entre escopos diferentes, corrigida junto com o
  motor de artefatos.
- [pitfalls.md](pitfalls.md) — armadilha nova: divisão por `/` em bash
  descarta o campo vazio antes da primeira barra.
- [decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>) —
  doze scripts por responsabilidade dos eventos `PreToolUse`/
  `PostToolUse` viram dois despachantes únicos
  (`dispatch_pretooluse.sh`, `dispatch_posttooluse.sh`).
- [findings.md](findings.md) — achado novo: portão geral de
  `AUTORIZO-TRAVA`, na segurança de edição, pulava checagens marcadas
  "sem exceção" -- revelado pelo primeiro teste integrado de ponta a
  ponta contra os dois despachantes (duas estruturas de projeto
  hospedeiro distintas, dezoito asserções, todas passando).
- [decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>) —
  os quatro ganchos `agent` e os cinco assistentes de `.claude/agents/`
  passam a descobrir a convenção declarada em tempo de execução, em vez
  de citar nome de pasta/documento/branch fixo.
- [findings.md](findings.md) — achado novo: os quatro ganchos `agent`
  citavam caminho fixo de instalação do próprio módulo, incompatível
  com decisions/0036.
- [decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>) —
  nona peça genérica: pendência resolvida sem ponteiro curto bloqueia
  o commit.
- [decisions/0053-branch-protegida-por-papel-substitui-nome-fixo.md](<../decisions/0053-branch-protegida-por-papel-substitui-nome-fixo.md>) —
  oitava peça genérica (branch protegida por papel) substitui
  `develop`/`main` em nove arquivos adicionais.
- [findings.md](findings.md) — achado novo: hardcode de
  `develop`/`main`/`CLAUDE.md` ia muito além do lembrete de
  `SessionStart` que motivou a pendência original.
- [decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>) —
  lacuna conformidade-real vs. proxy mitigada ao máximo mecanicamente
  possível, limite reconhecido por escrito em `concept.md`.
- [GUIA-RAPIDO.md](<../GUIA-RAPIDO.md>) — guia de configuração em
  linguagem simples, sem termo técnico, pra qualquer pessoa ou agente
  configurar o módulo sozinho.
- [decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>) —
  peça 2 ganha `depende-de-escrita=`, distinta de `depende-de=`
  (leitura).
- [decisions/0056-dois-ganchos-de-julgamento-removidos-por-inutilidade.md](<../decisions/0056-dois-ganchos-de-julgamento-removidos-por-inutilidade.md>) —
  checador geral do `Stop` e checagem de termo técnico removidos, sem
  substituto, por inutilidade confirmada.
- [decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) —
  nenhum gancho nativo `"type": "agent"` sobra no módulo -- auditor
  final e conteúdo repetido passam a exigir subagente real, chamado
  pela ferramenta Agent, nunca gancho nativo.
- [pitfalls.md](<pitfalls.md#2026-12-19-gancho-agent-trava-sozinho-quando-transcript-fica-grande-demais>) —
  achado ao vivo que motivou a correção: gancho `agent` trava sozinho
  com transcript grande, somado ao limite já conhecido de modo
  automático.
- [decisions/0057, nota de acompanhamento](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) —
  `revisor-conteudo-duplicado.md` apagado; `revisor-referencias-cruzadas.md`
  passa a cobrir os dois alcances (repositório inteiro; módulo atual)
  num arquivo de agente só.
- [decisions/0058-isolamento-do-formato-de-entrada-da-ferramenta-hospedeira.md](<../decisions/0058-isolamento-do-formato-de-entrada-da-ferramenta-hospedeira.md>) —
  formato de entrada da ferramenta de IA isolado em tradutores `hook_*`
  (substituído por decisions/0066).
- [decisions/0059-checagem-do-corpo-do-pr-tambem-via-body-file.md](<../decisions/0059-checagem-do-corpo-do-pr-tambem-via-body-file.md>) —
  corpo do PR conferido também quando vem de arquivo.
- [decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>) —
  as duas versões paralelas do módulo juntadas numa só; saem os
  verificadores que liam a conversa.
- [decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) —
  nenhuma regra de projeto no código do módulo; peças 10 e 11 novas.
- [decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) —
  reescrita de histórico e abertura de PR reconhecidas só no pedaço
  git/gh do comando.
- [decisions/0063-entrega-no-pr-com-etiqueta-e-pasta-limpa.md](<../decisions/0063-entrega-no-pr-com-etiqueta-e-pasta-limpa.md>) —
  entrega no comando de abrir PR, com etiqueta na resposta e pasta
  limpa, nunca por palavra da resposta.
- [decisions/0064-versao-sobe-uma-vez-por-tarefa.md](<../decisions/0064-versao-sobe-uma-vez-por-tarefa.md>) —
  versão sobe uma vez por tarefa.
- [decisions/0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md](<../decisions/0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md>) —
  revisores enxergam o trabalho ainda não salvo e usam a branch de
  integração declarada.
- [decisions/0066-projeto-chama-o-modulo-nada-copiado.md](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>) —
  o projeto chama o módulo na pasta dele, nada copiado, e o módulo não
  conhece ferramenta de IA nenhuma (interface própria, peça 12).
- [decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>) —
  assistente só lendo passa pelas travas de leitura.
- [decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>) —
  leitura vale até o resumo da conversa; cadeia julgada a cada edição.
- [decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) —
  vigias do git acham a biblioteca pela própria pasta.
- [decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>) —
  gabaritos de commit e de PR declarados pelo projeto, nenhum gabarito
  no módulo.
- [decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md](<../decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md>) —
  assistentes chamam os scripts do módulo pelo caminho, sem `bash`.
- [decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>) —
  assistente do módulo só faz o que a lista `pode:` dele declara.
- [decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>) —
  `AUTORIZO-TRAVA` libera só a trava que barrou, naquela ação, uma vez.
- [decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) —
  trava que só a pessoa resolve para o trabalho; lista de comandos
  permitidos no terminal.
- [decisions/0075-regras-protegidas-e-conferencias-do-git.md](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>) —
  a IA nunca mexe nas próprias regras nem pula as conferências do git.
- [decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>) —
  o vigia da mensagem de commit usa a biblioteca e confere a mensagem
  que o git grava.
- [decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>) —
  commit direto em branch protegida barrado também pelo vigia do git.
- [decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md](<../decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>) —
  projeto novo começa dentro das regras, sem nome de remoto fixo.
- [decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md](<../decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>) —
  a pasta de tarefa vale pelo lugar do arquivo e pelo efeito do comando.
- [decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) —
  o vigia do git julga o commit pelo comando do juiz que o projeto
  declara.
- [decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) —
  comando do git e do gh lido como eles mesmos leem.
- [decisions/0082-caminho-vale-pelo-lugar-que-indica.md](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>) —
  caminho vale pelo lugar que indica, a partir da pasta de trabalho.
- [decisions/0083-ultimo-do-escopo-e-sincronia-pelo-arquivo-inteiro.md](<../decisions/0083-ultimo-do-escopo-e-sincronia-pelo-arquivo-inteiro.md>) —
  último do escopo e sincronia conferidos pelo arquivo inteiro.
- [decisions/0084-resposta-do-juiz-lida-no-fim-sem-cerca.md](<../decisions/0084-resposta-do-juiz-lida-no-fim-sem-cerca.md>) —
  resposta do juiz lida no fim, sem cerca de código.
- [decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md](<../decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md>) —
  o gancho de remover pasta de tarefa remove a worktree.
- [decisions/0086-revisao-de-pr-vale-pra-branch-da-tarefa.md](<../decisions/0086-revisao-de-pr-vale-pra-branch-da-tarefa.md>) —
  a revisão de PR vale pra branch da tarefa.
- [decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md](<../decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md>) —
  vigias do git barram sem a biblioteca do módulo.
- [decisions/0088-assistentes-listam-arquivos-pelo-git.md](<../decisions/0088-assistentes-listam-arquivos-pelo-git.md>) —
  assistentes listam arquivos também pelo git.
- [decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md](<../decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>) —
  o conteúdo do commit é conferido pelo vigia do git, em todo commit.
- [decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) —
  o que muda de verdade é conferido pelo efeito, desde a última conferência.
- [decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>) —
  o fluxograma do projeto conduz a IA caixa a caixa.
- [decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>) —
  o fluxograma segue a tarefa até o fim e julga só o trabalho dela.
- [MANUAL.md](<../MANUAL.md>) — passo a passo curto pra ligar o
  módulo a qualquer projeto e qualquer ferramenta de IA.
- [findings.md](findings.md) — achados confirmados até agora.
- [tasks.md, Em aberto](<tasks.md#em-aberto>) — pendências abertas,
  todas com data explícita, nunca "hoje" ou "esta sessão".

Módulo recuperado por completo do histórico do git em 07-09-2026 --
os 28 arquivos (`decisions/`, `docs/`) tinham sumido do disco junto
com a remoção do repositório remoto (commit `3277638`), não só do
controle de versão; ver
[pitfalls.md](<pitfalls.md#2026-09-07-arquivos-do-modulo-somem-do-disco-junto-com-a-remocao-do-remoto>).

## Próximo passo

- [tasks.md, Em aberto](<tasks.md#em-aberto>) — pendências abertas;
  confirmação ao vivo numa sessão nova e instalação num segundo
  projeto hospedeiro. Quem for configurar um
  projeto hospedeiro pela primeira vez começa por
  [MANUAL.md](<../MANUAL.md>), não por `COMO-USAR.md`
  (referência técnica completa).

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 27-08-2026 | Criação inicial. | Criação inicial do módulo |
| 0.2.0 | 27-08-2026 | Acrescentados ponteiros para decisions/0006 a 0008. | Segunda rodada de correção: formato de resposta dos ganchos revisados por IA nunca era reconhecido como bloqueio pelo Claude Code |
| 0.3.0 | 28-08-2026 | Acrescentado ponteiro para decisions/0009 e para o MANUAL.md recriado como checklist. | Terceira rodada: auditoria linha a linha do CLAUDE.md contra o código real, seis checagens movidas do commit pro momento da edição, systemMessage acrescentado em toda checagem de julgamento |
| 0.4.0 | 28-08-2026 | Acrescentado ponteiro para decisions/0010. | Guarda de busca ampla trocada de gancho-por-ferramenta pra gancho único, genérico por formato de chamada |
| 0.5.0 | 28-08-2026 | Acrescentado ponteiro para decisions/0012 (ficha/síntese), retroativo a trabalho já feito nesta sessão sem registro. | Fechamento da lacuna de documentação da ficha/síntese |
| 0.6.0 | 28-08-2026 | Acrescentado ponteiro para decisions/0011; linha nova sobre as quatro checagens movidas pro momento da edição e o terceiro julgamento (C) de conteúdo duplicado. | Correção da falha aberta do filtro `if`; extensão da checagem de duplicação de conteúdo pro momento da edição |
| 0.7.0 | 28-08-2026 | Acrescentado ponteiro para decisions/0013; linha nova sobre a correção do bloqueio real dos ganchos (compactação, corrupção da ficha, AUTORIZO-TRAVA, itens 13/14-15). | Correção do bloqueio real dos ganchos de conformidade |
| 0.8.0 | 28-08-2026 | Acrescentado ponteiro para pitfalls.md, sem linha própria antes. | Correção do bloqueio real dos ganchos de conformidade -- fechamento |
| 0.9.0 | 28-08-2026 | Acrescentado ponteiro para decisions/0014; linha nova sobre a correção do formato de resposta em todo gancho de IA, e a remoção de dois deles. | Resolução de decisions/0014 |
| 0.10.0 | 29-08-2026 | Acrescentados ponteiros para decisions/0015 a 0017. | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.11.0 | 29-08-2026 | Acrescentado ponteiro para decisions/0018. | Resolução de [decisions/0018](<../decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md>) |
| 0.12.0 | 29-08-2026 | Acrescentado ponteiro para decisions/0019. | Resolução de [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) |
| 0.13.0 | 29-08-2026 | Acrescentado ponteiro para decisions/0020. | Resolução de [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>) |
| 0.14.0 | 07-09-2026 | Nota sobre a recuperação completa do módulo a partir do histórico do git. | Recuperação do módulo, ausente do disco desde a remoção em `3277638` |
| 0.14.0 | 03-09-2026 | Nenhum ponteiro novo (`tasks.md` já citado). Todo o conteúdo deste módulo (e do resto do material local -- `.claude/agents/`, `.claude/hooks/`, `.claude/settings.json`, `scripts/`, `MANUAL.md`, entre outros) tinha sido apagado do disco por engano num commit anterior que devia só retirar do controle de versão -- restaurado a partir do commit pai desse commit. Pendência de confirmação dos quatro revisores de PR ganha ponto novo: confirmar isso especificamente de dentro de uma worktree de tarefa, não só na pasta principal -- ainda sem confirmação, nem a favor nem contra. | Achado durante a tarefa "aviso-radio-desligado-tela-jogo" do módulo motor |
| 0.15.0 | 04-09-2026 | Acrescentado ponteiro para decisions/0021. | Resolução de [decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>) |
| 0.16.0 | 04-09-2026 | Nenhum ponteiro novo (`decisions/0021` já citada). Os arquivos reais das ferramentas internas (`.claude/agents/`, `.claude/hooks/`, `.claude/settings.json`, `.claude/skills/`, `scripts/`, `MANUAL.md`, `FRASES-DE-CONFIRMACAO.md`, `configurar-protecao-branch.sh`, `.vale.ini`/`.vale/`, `.github/pull_request_template.md`, `.gitattributes`) passam a existir dentro deste mesmo repositório -- antes só existiam na pasta principal do NEXO. Os dois links pra `MANUAL.md`, escritos apontando pra fora do repositório desde a extração, corrigidos pra apontar pra dentro dele. | Nota de acompanhamento em [decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>) |
| 0.17.0 | 04-09-2026 | Acrescentado ponteiro para decisions/0022. | Resolução de [decisions/0022](<../decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>) |
| 0.18.0 | 08-09-2026 | Acrescentados ponteiros para decisions/0023 a 0026. | Unificação do frescor de leitura por tokens estimados; negação mecânica de comando de Bash que mostra conteúdo de arquivo; atalho de pasta ligando a raiz ao clone; separação da checagem de emoji em fato mecânico |
| 0.19.0 | 08-09-2026 | Acrescentados ponteiros para decisions/0027 e 0028. | Correção do efeito colateral da leitura obrigatória sobre ferramenta sem caminho de arquivo; lista de leitura obrigatória passa a ser lida do arquivo de instruções do projeto hospedeiro, agnóstica de projeto |
| 0.20.0 | 08-09-2026 | Acrescentados ponteiros para decisions/0029, 0030 e `COMO-USAR.md`. | Caminho de worktree a ligar deixa de ser lista fixa; checagem de autorização nos ganchos de IA corrigida (usava comando negado); guia de instalação novo, `README.md` corrigido pra não tratar o projeto de origem como único uso possível |
| 0.21.0 | 09-09-2026 | Acrescentados ponteiros para decisions/0031 e 0032. | Duas ADRs retroativas (`pre_pr_review_check.sh`, `worktree_create_setup.sh`); `tasks.md` reescrito com data explícita em todo item |
| 0.22.0 | 09-09-2026 | Acrescentado ponteiro para decisions/0033. | Bloqueio do evento `Stop` que só a pessoa resolve passa a perguntar uma vez só, sem repetir sem fim enquanto não chega mensagem nova de verdade |
| 0.23.0 | 10-09-2026 | Acrescentados ponteiros para decisions/0034 e 0035; `MANUAL.md` passa a morar só na raiz do projeto onde este módulo nasceu, fora do que este módulo distribui; dois links quebrados pra `MANUAL.md` removidos. | Instalação de um comando só (`scripts/instalar.sh`); leitura do `CLAUDE.md`/transcrição livre de leitura obrigatória |
| 0.24.0 | 10-09-2026 | Acrescentado ponteiro para decisions/0036; linha nova sobre `README.md`/`CONVENCOES.md` não citarem o nome do projeto onde este módulo nasceu. | Resolução de [decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>) |
| 0.25.0 | 10-09-2026 | Linha nova sobre o relato de `pre_git_rules.sh` finalmente reproduzido ao vivo. | Fechamento de pendência aberta desde 29-08-2026 |
| 0.26.0 | 16-09-2026 | Nenhum ponteiro novo (`tasks.md` já citado). Commit de recuperação (`recuperacao-10-09-2026`) emendado com a reconstrução de 10 a 16-09-2026, antes solta sem commit. | Achado durante correção dos ganchos de PR/commit do projeto hospedeiro NEXO |
| 0.27.0 | 18-12-2026 | Acrescentados ponteiros para decisions/0037 e 0038. | Resolução de [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>) e [decisions/0038](<../decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>) |
| 0.28.0 | 19-12-2026 | Acrescentados ponteiros para `lib/convencao.sh`, decisions/0039 a 0049, e os achados/armadilhas novos de findings.md/pitfalls.md. | Implementação das sete peças genéricas de convenção de projeto |
| 0.29.0 | 19-12-2026 | Acrescentado ponteiro para decisions/0050 e o achado novo de findings.md. | Resolução de [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>) |
| 0.30.0 | 19-12-2026 | Próximo passo reescrito pra citar as três frentes deferidas desde o início desta generalização (hardcode de `.claude/agents`, transição de pendência pra ADR, lacuna real-vs-proxy), em vez de pendências antigas já resolvidas. | Registro das duas pendências novas em `tasks.md` |
| 0.31.0 | 19-12-2026 | Acrescentado ponteiro para decisions/0051 e o achado novo de findings.md; próximo passo atualizado. | Resolução de [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>) |
| 0.32.0 | 19-12-2026 | Acrescentados ponteiros para decisions/0052 a 0054, os dois achados novos de findings.md e `GUIA-RAPIDO.md`; próximo passo reescrito -- nenhuma frente estrutural segue deferida. | Resolução de [decisions/0052](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>) a [decisions/0054](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>) |
| 0.33.0 | 19-12-2026 | Acrescentados ponteiros para decisions/0055 a 0057 e a armadilha nova de pitfalls.md; próximo passo reescrito -- o bloqueio real de gancho `agent` sob modo automático, nunca resolvido antes (só mitigado), foi resolvido de vez removendo todo gancho nativo desse tipo. | Resolução de [decisions/0055](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>) a [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) |
| 0.34.0 | 20-12-2026 | Acrescentado ponteiro para a nota de acompanhamento de decisions/0057; contagem de assistentes corrigida de sete pra seis no próximo passo. | Unificação de `revisor-conteudo-duplicado.md` dentro de `revisor-referencias-cruzadas.md`, por dois alcances -- risco de divergência já registrado em decisions/0057 |
| 0.35.0 | 21-12-2026 | Acrescentados ponteiros para decisions/0058 a 0061 e para findings.md; próximo passo reescrito. | Resolução de [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>) e [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) |
| 0.36.0 | 21-12-2026 | Acrescentados ponteiros para decisions/0062 a 0069; ponteiro de decisions/0066 cobre a interface própria do módulo, sem ferramenta de IA; ponteiro para `MANUAL.md`; próximo passo só com confirmação ao vivo e segundo projeto hospedeiro, e aponta o `MANUAL.md` pra quem configura um projeto pela primeira vez. | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) |
| 0.37.0 | 21-12-2026 | Acrescentado ponteiro para decisions/0070. | Resolução de [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>) |
| 0.38.0 | 21-12-2026 | Acrescentado ponteiro para decisions/0071. | Resolução de [decisions/0071](<../decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md>) |
| 0.39.0 | 27-12-2026 | Acrescentados ponteiros para decisions/0072, 0073, 0074 e 0075. | Resolução de [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>), [decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>), [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) e [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>) |
| 0.40.0 | 28-12-2026 | Acrescentados ponteiros para decisions/0076 a 0080; ponteiro de decisions/0049 marcado como substituído. | Resolução de [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>) a [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.41.0 | 31-12-2026 | Acrescentados ponteiros para decisions/0081 a 0090. | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
| 0.42.0 | 01-01-2027 | Acrescentado ponteiro para decisions/0091. | Resolução de [decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>) |
| 0.43.0 | 01-01-2027 | Acrescentado ponteiro para decisions/0092. | Resolução de [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>) |
