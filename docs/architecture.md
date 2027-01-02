# Architecture — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Architecture |
| Versão | 0.23.0 |
| Data | 01-01-2027 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Descreve como o módulo é construído por dentro — layout de arquivos,
> pacote, fronteiras, fluxo de dados técnico. É o "como" que corresponde
> ao "o quê" do `concept.md`; lido logo em seguida, quando existir.
>
> Implementação de código deriva sempre daqui e do contrato em
> `schemas/` — nunca o contrário. Este módulo não tem `schemas/`: o
> dado que ele consome é a entrada que a ferramenta de IA de cada
> projeto entrega, lida pelo mapa que o próprio projeto declara (peça
> 12, `chamada`) -- não há contrato do módulo pra gerar aqui.
>
> Cada seção segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> resumo simples primeiro, detalhe técnico depois.

## Índice
- [Layout](#layout)
- [Controle de versão](#controle-de-versão)

## Layout

*Em resumo:* cada gancho é o próprio documento de si mesmo -- o
comentário no topo de cada arquivo explica o que ele faz e qual regra
do projeto ele aplica. Nenhum índice à parte, dentro deste módulo,
repete essa relação -- um projeto hospedeiro pode manter o próprio
checklist, do lado de fora (ver
[`COMO-USAR.md`, Prática recomendada](<../COMO-USAR.md#prática-recomendada-fora-do-que-o-módulo-checa-sozinho>)).

*Em detalhe técnico:*

- Interface do módulo -- nenhuma ferramenta de IA é conhecida dentro
  dele (ver
  [decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>)).
  O projeto chama o módulo na pasta dele, nada é copiado pra dentro
  do projeto, e o arquivo do próprio projeto que configura a
  ferramenta de IA liga cada momento dela a um gancho de `ganchos/`,
  com a variável `CONFORMIDADE_PROJETO` (qualquer pasta do projeto).
  O módulo trabalha sempre a partir da pasta principal do repositório,
  achada pelo git (`projeto_pela_pasta_principal`, `lib/common.sh`):
  declaração, estado e pasta de tarefas são dela, nada é copiado nem
  ligado em cada worktree, e a leitura obrigatória feita na worktree
  vale pelo mesmo documento (`na_arvore_atual`). O arquivo
  de declaração do projeto é achado pela chave
  `conformidade.declaracoes` da configuração do git do projeto
  (escrita por `scripts/instalar.sh`) -- fonte única pros ganchos,
  vigias do git e scripts de consulta. No arquivo de declaração, o
  bloco `chamada` (peça 12) diz onde fica o estado, como ler cada dado
  da entrada recebida (expressão `jq` por nome de dado), que nome de
  ação da ferramenta corresponde a cada tipo de ação do módulo, e como
  embrulhar cada aviso de saída. Bloqueio é código de saída 2 com o
  motivo na saída de erro. O arquivo do projeto só chama: todo gancho
  é do módulo, inclusive o juiz (`assistentes/juiz.md`), que o projeto
  liga no mecanismo de verificador de IA da própria ferramenta, nos
  momentos de edição e resposta; no commit, o vigia do git o chama pelo
  comando `juiz:` do bloco `chamada` (peça 12), com o texto de
  `juiz_chamada` e dados de origem `vigia-do-git` (ver
  [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>)); as perguntas são declaração do projeto (peça 13).
- `ganchos/*.sh` -- um script por momento do trabalho, com nome do
  momento, nunca de evento de ferramenta:
  `mensagem-da-pessoa.sh` (`AUTORIZO-TRAVA`, que libera só a trava
  pendente -- a última liberável que barrou uma ação da sessão
  principal -- naquela ação, uma vez, ver
  [decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>); a exceção própria e mais
  estreita `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA` mais as frases
  declaradas em `frase-sobrescrever:`, e as frases de confirmação dos
  portões declarados -- ver
  [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>)),
  `conversa-resumida.sh` (apaga as leituras da sessão e avisa: reler o
  arquivo de instruções, branches protegidas e os lembretes declarados,
  peça 11),
  `inicio-da-sessao.sh`
  (arquiva a pasta de estado de sessões paradas há mais de 3 dias),
  `conferir-leitura-obrigatoria.sh`
  (confere, no início da sessão, se cada documento da lista de leitura
  obrigatória declarada existe de verdade),
  `fim-da-resposta-fatos.sh` (fatos de worktree e base de PR),
  `fim-da-resposta-padroes.sh` (padrões declarados sobre a resposta
  final -- emoji, a etiqueta exigida depois de um comando declarado,
  o que o projeto declarar; o momento de entrega nunca é reconhecido
  por palavra da resposta, e sim pelo comando que abre o PR -- ver
  [decisions/0063](<../decisions/0063-entrega-no-pr-com-etiqueta-e-pasta-limpa.md>)),
  `fim-da-sessao.sh` (arquiva a pasta de estado da sessão),
  `remover-pasta-de-tarefa.sh` (roda o declarado em
  `worktree: antes-de-remover` e remove a worktree pelo git, sem forçar
  -- ver [decisions/0085](<../decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md>)), `linha-de-status.sh`,
  `criar-pasta-de-tarefa.sh` (cria a worktree na pasta de tarefas
  declarada, a partir da ponta da branch de integração --
  `ponta_da_branch`: a cópia do remoto, buscada na hora, quando ela
  existe lá; senão a local; remoto por `remoto_da_branch`, sem nome fixo
  --; recusa repositório sem commit, branch de integração inexistente e
  remoto que não responde, dizendo o caminho; nada é copiado nem ligado
  nela, ver [decisions/0078](<../decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>)),
  `depois-de-entrar-na-pasta-de-tarefa.sh` (corrige worktree criada
  por mecanismo da própria ferramenta, sem passar pelo gancho de
  criar, pela mesma `ponta_da_branch`).
- `ganchos/antes-da-acao.sh` -- o gancho de antes de cada ação
  (qualquer ação) -- ver
  [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>).
  Cobre, em seções isoladas por subshell: bloqueio sem resposta
  (depois de trava que só a pessoa resolve, nenhuma ação passa até a
  mensagem seguinte dela -- ver
  [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)), regras protegidas e conferências do git (a IA nunca
  escreve nem cita no terminal a pasta do módulo, o arquivo de regras,
  a ligação no git e o que o projeto declarar -- peça 16 --, nem pula
  as conferências do git; seção 0p, ver
  [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>)), assistente do módulo
  (reconhecido pelo dado `assistente-nome` ou por pedir as próprias
  instruções) só com ação da lista `pode:` do arquivo dele, sem
  exceção, antes de qualquer padrão do projeto, e com a aprovação da
  ação da lista como decisão final, se o projeto declarar `saida:
  permitir` (`assistente_permite`, `lib/common.sh` -- ver
  [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>)),
  comandos permitidos no terminal (peça 15, cada pedaço do comando,
  pela separação de `comando_pedacos`, `lib/common.sh`, ver
  [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)), padrões declarados sobre o nome da ação e sobre o comando (peça 5,
  `superficie=acao` e `comando`; bloqueia ou pergunta -- a pergunta só
  sai no fim, depois de todo padrão conferido), leitura manual
  obrigatória
  (assistente que só lê,
  identificado pelo dado `assistente`, passa direto, assim como os
  comandos de consulta do módulo (`scripts/cadeia.sh`,
  `scripts/consulta.sh`), ver
  [decisions/0067](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>) --
  só os scripts do próprio módulo, pelo caminho, ver
  [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>));
  o arquivo de declaração e a transcrição da sessão são liberados
  sempre, mesmo com leitura obrigatória pendente -- ver
  [decisions/0035](<../decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md>)),
  segurança de edição
  (ações `escrever`/`editar`, peças 2 a 7 e 10, pasta de estado nunca
  escrita pela IA,
  incluindo `depende-de-escrita=` e citação que exige leitura; a peça 10
  vale pelo lugar do arquivo, `fora_da_pasta_de_tarefa`), pasta de
  tarefa no terminal (seção 2t: destino de redirecionamento fora dela;
  no fim do gancho, `efeito_preparar` guarda os retratos conferidos pelo
  efeito -- ver [decisions/0079](<../decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>)
  e [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)),
  higiene de commit (inclui arquivo que exige companheiro), regras de
  git/gh (reescrita de histórico e abertura de PR reconhecidas só no
  pedaço do comando que é de fato git/gh -- ver
  [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>);
  o pedaço git lido como o git lê -- `git_pedaco_ler`,
  `git_pedaco_expandir_apelido`, as branches que ele reescreve ou apaga
  (`comando_reescritas`) e as que um merge traz (`git_alvos_de_merge`)
  -- ver [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>);
  reescrita de branch protegida feita de outro jeito é vista depois, pelo
  efeito (decisions/0090);
  inclui os dois pontos que só aceitam
  `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA`, nunca `AUTORIZO-TRAVA` --
  reescrever histórico ou commitar direto numa branch protegida; o commit
  direto é decidido por `commit_direto_em_branch_protegida`, a mesma
  função do vigia `pre-commit`, e, com a frase valendo, anotado pra esse
  vigia por `commit_direto_liberar` -- ver [decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>)),
  revisão de PR (confere se a revisão de PR da branch da tarefa está em
  dia -- ver
  [decisions/0031](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>)
  e [decisions/0086](<../decisions/0086-revisao-de-pr-vale-pra-branch-da-tarefa.md>)),
  gabaritos de commit e de PR declarados pelo projeto (peça 14: leitura
  do gabarito antes do commit e do PR, e cada seção declarada presente
  no texto -- ver
  [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>)),
  e checagem antes de rodar um comando declarado (artefato `comando=`
  com `depende-de=` -- ver
  [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>)).
- `ganchos/depois-da-acao.sh` -- o gancho de depois de cada ação.
  Cobre, em seções isoladas por subshell: rastro de edição
  (`escrever`/`editar`), rastro de leitura (`ler`, nunca a de um
  assistente -- decisions/0067) e, depois da leitura de artefato
  `fluxo=sim`, a pergunta se precisa escrever ali (decisions/0073), log de comando declarado, marca de
  comando que exige algo na resposta (`tipo=exigido-apos-comando`,
  decisions/0063), lembrete de pós-merge declarado (`terminal`, cada
  um com o próprio auto-portão) e, por último, o que mudou de verdade
  desde a última conferência (`efeito_conferir`: caminho protegido,
  branch protegida, commit que não passou pelos vigias, o que a branch de
  integração recebeu, o que fica fora da pasta de tarefa), que para o
  trabalho até a pessoa responder (seção 4, decisions/0090); a mesma
  conferência, mais o PR aberto da branch (`pr_abertos_pendencias`), roda
  no fim de cada resposta (`fim-da-resposta-fatos.sh`).
- `fluxograma/` -- peça 17, fluxograma caixa a caixa (ver
  [decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>)).
  O projeto liga o script dela à ferramenta de IA em cada momento, com a
  variável `FLUXOGRAMA_REGRAS`. Usa `bash`, `git` e `jq` (e `gh`, pra
  PR).
  - `fluxograma.sh <momento>` -- a entrada: lê a entrada da ferramenta
    pelo bloco da peça, chama o núcleo e devolve a decisão (código de
    saída 2 e motivo na saída de erro; aviso na saída padrão, no formato
    de `saida:`). Momentos `antes-da-acao`, `depois-da-acao`,
    `mensagem-da-pessoa`, `fim-da-resposta`, `conversa-resumida`,
    `linha-de-status`; consultas `estado` e `vocabulario`.
  - `nucleo.sh` -- leitura do bloco (campos com aspas e listas separadas
    por vírgula), da entrada (`campo:`, `acao:`) e do formato de aviso
    (`saida:`); os fatos que oferece às unidades (arquivos mudados pelo
    trabalho, arquivos da pasta de trabalho, commits do trabalho, leituras,
    comandos rodados), com a classe de cada commit (do trabalho ou de fora);
    divisão do comando em pedaços e palavras como o shell lê, conservadora
    (o que ela não divide com certeza fica sem reconhecimento), com os
    elementos terminados em NUL; caminho com `*` e `**`; forma de comando;
    o lugar (pasta de trabalho e branch) e o andamento que a sessão segue;
    de quais caixas cada uma depende (`depois=`), caixas atuais, o que as
    caixas já alcançadas permitem, a caixa a que cada coisa conta,
    passagem, reconferência das cumpridas, reabertura, recomeço; espera
    pela pessoa e liberação (`AUTORIZO-FLUXO`); conferência depois da ação,
    comparando o que cada ação observa com a última conferência do mesmo
    lugar; frases da pessoa, linha a linha; linhas da resposta; avisos.
  - `acoes/<nome>.sh` e `verificacoes/<nome>.sh` -- o vocabulário, uma
    unidade por arquivo, carregada pela lista da pasta; o comentário do
    topo diz o que ela é e o alvo que pede (fonte de `vocabulario`).
    Contrato de uma ação: `FX_ELEMENTOS_<nome>` (os tipos de coisa que ela
    julga -- um pedaço de comando, um arquivo lido, uma pasta onde se
    procura, um arquivo escrito, uma ação pelo nome, ou o tipo de efeito de
    uma ação) e `fx_acao_<nome> <alvo> <tipo> <valor>` (0 = esta ação, com
    este alvo, cobre essa coisa); a ação que observa o que muda declara
    `FX_EFEITO_<nome>` (o tipo de cada mudança), `fx_acao_<nome>_retrato`
    (linhas `<chave><TAB><marca>` do que ela vê agora),
    `FX_RETRATO_NO_FIM_<nome>=sim` (só olha no fim da resposta) e
    `fx_acao_<nome>_texto`; o retrato sai com 1 quando não consegue olhar
    agora; `FX_ACAO_SEM_ALVO_<nome>=sim` na ação que não leva alvo. Contrato de uma verificação:
    `fx_verificacao_<nome> <alvo> <desde>` (`desde` é o momento em que a
    caixa ficou atual), que responde por `fx_sim <prova>` ou
    `fx_nao <o que falta>`, e `FX_CONFERE_DEPOIS_<nome>=sim` na que continua
    conferida depois de a caixa passar, e `FX_VERIFICACAO_SEM_ALVO_<nome>=sim`
    na que não leva alvo (caixa que declara alvo pra unidade assim é erro de
    configuração). Unidade nova é só um arquivo a mais numa dessas pastas.

  Estado, na pasta de `estado:`: por andamento, que é o da branch
  (`<estado>/branches/<branch>/`), `partida` (o commit em que o fluxograma
  viu a branch), `caixas` (os ids declarados, com as caixas de que cada uma
  depende, e, por caixa, o estado -- aberta, cumprida, pulada --, a hora e
  a prova), `desde` (a hora em que cada caixa atual ou resolvida ficou
  atual), `confirmadas`, `historico` (uma linha por passagem, reabertura,
  recomeço, pulo, confirmação, bloqueio e liberação), `comandos` (cada
  comando rodado, com a hora e o código de saída), `retrato.<ação>` e
  `lugar.<ação>` (o que cada ação viu na última conferência, e onde), e,
  por lugar, `lugar-<lugar>.commits` (a classe de cada commit que a peça
  já viu ali) e `lugar-<lugar>.olhou` (a última vez que olhou o lugar); por
  sessão (`<estado>/sessoes/<sessao>/`), `andamento` (a branch do
  andamento que ela segue), `lidos`, `espera`, `pendente` (a última ação
  barrada que a frase pode liberar), `liberada`, `em-uso` (a ação
  liberada, até a conferência depois dela), `avisada` (a última caixa
  avisada à IA) e, por andamento (`andamentos/<branch>/`), `mostradas` (as
  linhas que uma resposta barrada desta vez já mostrou) e `vista` (quanto
  do histórico a última resposta aceita já mostrou).
- `ganchos/lib/common.sh` -- funções compartilhadas (leitura da
  entrada pelo mapa do projeto, `entrada <dado>`, e saída de aviso no
  formato declarado, `saida_aviso`/`saida_perguntar`; pasta de estado
  declarada; `AUTORIZO-TRAVA`, normalização de caminho, detecção
  de emoji e de esquema impuro, recorte de um comando de terminal nos
  pedaços que rodam como comando separado (decisions/0062), validade
  de uma leitura -- vale até a conversa ser resumida, nunca medida pela
  conversa ([decisions/0068](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>)) --,
  pasta de estado sem bloquear (`pasta_de_estado`), pastas de trabalho
  do projeto (`pastas_de_trabalho_do_projeto`, `pasta_de_trabalho_de`;
  `dentro_do_projeto` por elas), assistente do módulo pela variável
  `CONFORMIDADE_ASSISTENTE` (`assistente_pela_variavel`), e a
  ficha/síntese: um resumo compacto
  do estado atual da sessão -- "isto já foi lido/editado, há quantas
  ações" -- mantido incrementalmente, pra checagens não precisarem
  reler o diário completo a cada chamada; o diário completo continua
  existindo do lado, como prova bruta).
- `ganchos/lib/convencao.sh` -- as peças genéricas de
  convenção de projeto: descoberta do arquivo de declaração do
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
  pasta de trabalho separada, lembretes, a chamada (como o projeto
  chama o módulo), os julgamentos por IA (perguntas por momento e
  arquivo), os gabaritos de texto por momento (mensagem de commit,
  corpo de PR), os comandos permitidos no terminal e os caminhos
  protegidos -- mais as funções da
  própria tarefa (branch de integração, ponto onde a tarefa começou,
  arquivos que ela mexeu, salvos em commit ou não), usadas pela trava
  de versão e pelos revisores (ver
  [decisions/0064](<../decisions/0064-versao-sobe-uma-vez-por-tarefa.md>)
  e
  [decisions/0065](<../decisions/0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md>)).
  Cada leitor só pega as
  linhas da própria etiqueta dentro do bloco. Toda
  declaração mora no arquivo de declaração do projeto hospedeiro
  (localizado por `instructions_file_path`), dentro de um bloco
  marcado por par de comentário HTML -- um bloco por peça; o módulo
  nunca conhece nome de pasta, documento, quantidade, ordem, frase,
  branch nem ferramenta de projeto algum. Todo gancho dá `source` nos
  dois (`lib/common.sh` e `lib/convencao.sh`). `scripts/hooks/pre-push`,
  `pre-rebase` e `pre-commit` (vigias nativos do git, fora da
  ferramenta de IA) também dão `source` nos dois -- achados pela
  própria pasta do vigia, dentro do módulo, em qualquer pasta de
  trabalho do projeto ([decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>));
  sem ela, barram ([decisions/0087](<../decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md>));
  `pre-commit` confere também o conteúdo do commit, pela mesma função da
  seção 3 de `antes-da-acao.sh` (`commit_conteudo_violacoes` -- ver
  [decisions/0089](<../decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>)) -- e começam por
  `iniciar_pelo_git` (pasta principal do repositório e arquivo de
  declaração, pelo git), pra checar branch protegida (peça 8) e achar o começo da
  tarefa (decisions/0064) -- sem chamar `read_input`/`entrada`, que
  dependem de `jq` e da entrada da ferramenta, que esses vigias nunca
  recebem. `scripts/hooks/commit-msg` também: lê a peça 5 pela
  biblioteca (`padrao_checar`, `padrao_checar_linhas`), sem leitor
  próprio; só o julgamento do commit usa `jq` (ver
  [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>)). Sintaxe completa de
  cada peça e o mapeamento item a item com o código anterior: ver
  `COMO-USAR.md` e [decisions/0039](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>)
  a [decisions/0049](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>).
- `scripts/hooks/` -- vigias nativos do git (`commit-msg`, `pre-push`,
  `pre-rebase`, `pre-commit`) -- rodam pra qualquer commit, de
  qualquer ferramenta ou pessoa.
  `pre-commit` compara a versão de cada documento com o começo da
  própria tarefa, nunca com o último commit -- um documento sobe de
  versão uma vez por tarefa (ver
  [decisions/0064](<../decisions/0064-versao-sobe-uma-vez-por-tarefa.md>)) --, e barra
  commit direto em branch protegida, salvo o que a frase da pessoa
  liberou pela IA (`commit_direto_liberado`). `commit-msg` confere a
  mensagem como o git vai gravar e, com `juiz:`, chama o juiz no commit.
  Cherry-pick e revert sem conflito, `am` e `merge --ff-only` não passam
  por `pre-commit` nem `commit-msg`.
- `scripts/cadeia.sh` -- imprime, pela declaração do projeto, a cadeia
  do fluxo de um arquivo (`artefato_cadeia`, `lib/convencao.sh`): o
  comando que o juiz roda (`contexto=cadeia`, peça 13) pra saber quais
  documentos ler -- ver [decisions/0068](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>).
- `scripts/consulta.sh` -- consultas de leitura à declaração do
  projeto e ao git da tarefa, pros assistentes (instruções de cada
  assistente, com a pasta do módulo na primeira linha, de qualquer
  pasta; branch de integração,
  arquivos da tarefa, começo da tarefa, artefatos, sincronias, portões,
  padrões, julgamentos, dados da entrada, formato da resposta do juiz,
  arquivo de declaração, pasta de estado, texto de chamada do juiz pro
  momento -- `chamada-do-juiz`, de qualquer pasta), mais o registro de
  que a revisão de PR da branch da pasta atual rodou.
- `scripts/instalar.sh` -- liga o módulo a um projeto, um comando só,
  rodado da raiz do projeto: escreve só na configuração do git do
  projeto (`conformidade.declaracoes` e `core.hooksPath` apontando pra
  `scripts/hooks` do módulo) -- ver
  [decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>).
  `scripts/instalar-hooks.sh` faz o mesmo no repositório atual, sem a
  checagem de raiz -- usado pro próprio repositório do módulo, com
  `regras-proprias.md` como arquivo de declaração.
- `.vale.ini`/`.vale/` -- estilo de prosa opcional do repositório do
  módulo. Nenhum gabarito de commit ou de PR mora no módulo (peça 14).
- `decisions/` — uma ADR por escolha real entre
  alternativas feita neste módulo (momento de gancho, forma de
  comparar caminho, heurística de detecção, onde uma checagem nova
  entra). Pendência de formalizar, aqui, decisões estruturais já
  tomadas antes deste módulo existir como módulo — ver
  [`tasks.md`](tasks.md).
- `assistentes/` -- instruções em texto puro, uma por assunto que
  depende de julgamento: o juiz, chamado pelo projeto nos momentos de
  edição, commit e resposta; os revisores e o fiscal, chamados
  manualmente (ver
  [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>)).
  O projeto liga cada uma na própria ferramenta de IA, apontando pro
  arquivo na pasta do módulo:
  `revisor-referencias-cruzadas.md`, `revisor-testes.md`,
  `revisor-visao-de-conjunto.md`, `revisor-valores-fixos.md` -- o que
  cada um olha está descrito no próprio arquivo dele, fonte única.
  `fiscal-das-instrucoes.md` cobre outro
  papel (retrato do meio de uma tarefa, não revisão de PR).
  `revisor-referencias-cruzadas.md` cobre
  dois alcances, no mesmo arquivo (nunca dois arquivos que
  podem divergir -- ver decisions/0057, nota de acompanhamento):
  "repositório inteiro" (uso original, pela revisão de PR, contra
  referência faltando entre módulos) e "módulo atual" (chamado direto,
  contra duplicação de conteúdo dentro do MESMO escopo). Todos
  descobrem a convenção declarada do projeto hospedeiro via
  `scripts/consulta.sh` em vez de nome fixo -- a branch de integração
  e a lista de arquivos da tarefa (salvos em commit ou não) usadas nos
  quatro revisores de PR vêm de `branch-de-integracao` e
  `arquivos-da-tarefa`, nunca assumidas -- ver decisions/0051 e
  [decisions/0065](<../decisions/0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md>).
  `juiz.md` -- julga uma edição, um commit ou uma resposta contra as
  perguntas declaradas (peça 13) e responde no formato declarado (peça
  12); no commit, também chamado pelo vigia do git (`juiz:`), com dados
  de origem `vigia-do-git`. `revisar-pr.md` -- o procedimento que chama os quatro
  revisores acima de uma vez, em paralelo, e registra que a revisão
  rodou. Cada revisor também pode ser chamado sozinho.
- `regras-proprias.md` -- declaração das regras do próprio
  repositório do módulo (ver [CONTRIBUINDO.md](../CONTRIBUINDO.md)).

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
| 0.17.0 | 21-12-2026 | Reescrita de histórico e abertura de PR reconhecidas só no pedaço git/gh do comando; entrega no comando de abrir PR, com pasta limpa e etiqueta exigida na resposta (`tipo=exigido-apos-comando`); `pre-commit` compara a versão com o começo da tarefa; funções da própria tarefa e cadeia do fluxo (`scripts/cadeia.sh`) em `lib/convencao.sh`; o projeto chama o módulo, nada copiado, e o módulo não conhece ferramenta de IA nenhuma -- ganchos em `ganchos/` com nome de momento, assistentes em texto puro em `assistentes/`, entrada lida e saída embrulhada pelo bloco `chamada` do projeto (peça 12), arquivo de declaração pela configuração do git, `scripts/consulta.sh` pros assistentes, juiz das perguntas declaradas (peça 13), padrões sobre o nome da ação, pasta de estado protegida, nada em pasta de ferramenta de IA, declaração e estado lidos da pasta principal do repositório, sem atalho nem cópia em cada worktree; sem `session_start_sync_modulo.sh`; modelo de PR do módulo como padrão; assistente só lendo passa pelas travas de leitura; leitura vale até a conversa ser resumida; vigias do git acham a biblioteca pela própria pasta. | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) |
| 0.18.0 | 21-12-2026 | `lib/convencao.sh` com catorze peças: gabaritos de texto por momento (mensagem de commit, corpo de PR), declarados pelo projeto; a checagem do corpo do PR deixa de ter caminho e formato de modelo fixos, e o modelo de PR do módulo sai. | Resolução de [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>) |
| 0.19.0 | 27-12-2026 | Assistente do módulo só com ação da lista `pode:` do arquivo dele (`antes-da-acao.sh`, seção 0a, antes dos padrões do projeto; `assistente_permite` e funções de caminho e de comando em `lib/common.sh`); liberação dos scripts de consulta na leitura obrigatória só pros scripts do módulo, tirados das listas; instruções de cada assistente pela consulta `instrucoes <nome>` de `scripts/consulta.sh`; `AUTORIZO-TRAVA` presa à trava e à ação (`trava_liberada`, `block_absoluto`, `lib/common.sh`); pergunta de `fluxo=sim` depois da leitura, em `depois-da-acao.sh`; quatro formas de bloqueio, pelo que aceitam e por quem resolve, e marca de bloqueio sem resposta (seção 00); peça 15, comandos permitidos no terminal (seção 0t); peça 16 e seção 0p, regras protegidas e conferências do git. | Resolução de [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>), [decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>), [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) e [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>) |
| 0.20.0 | 28-12-2026 | `commit-msg` pela biblioteca, sem leitor próprio (`padrao_checar_linhas`); `pre-commit` barra commit direto em branch protegida (`commit_direto_em_branch_protegida`, liberação presa ao commit da IA por `commit_direto_liberar`/`commit_direto_liberado`); remoto sem nome fixo e ponta da branch de integração (`remoto_da_branch`, `ponta_da_branch`); pasta de tarefa pelo lugar do arquivo, pelo redirecionamento (seção 2t) e pelo efeito (retrato, seção 4 de `depois-da-acao.sh`); juiz do commit pelo vigia do git (`juiz:`, `juiz_chamada`, consulta `chamada-do-juiz`) e assistente do módulo pela variável `CONFORMIDADE_ASSISTENTE`. | Resolução de [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>) a [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.21.0 | 31-12-2026 | Pedaço git lido como o git lê (apelido, abreviação, branch nomeada, alvos do merge); caminho pela raiz da pasta de trabalho; conteúdo do commit conferido pelo vigia do git; o que muda de verdade conferido desde a última conferência, depois de cada ação e no fim de cada resposta; remoção de pasta de tarefa pelo git; revisão de PR presa à branch; vigias do git barram sem a biblioteca. | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
| 0.22.0 | 01-01-2027 | Peça 17, fluxograma caixa a caixa, na pasta `fluxograma/` (`fluxograma.sh`, `nucleo.sh`, `acoes/`, `verificacoes/`), ligada pelo projeto à ferramenta de IA; peças sem contagem fixa. | Resolução de [decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>) |
| 0.23.0 | 01-01-2027 | Peça 17: andamento que a sessão segue e lugar de onde saem os fatos; classe de cada commit (do trabalho ou de fora) e arquivos mudados pelo trabalho; elementos terminados em NUL e comando lido como o shell lê; reconferência das caixas cumpridas (`FX_CONFERE_DEPOIS_<nome>`); unidade que não leva alvo (`FX_ACAO_SEM_ALVO_<nome>`, `FX_VERIFICACAO_SEM_ALVO_<nome>`); retrato que não consegue olhar; frases linha a linha; estado por lugar e por andamento da sessão. | Resolução de [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>) |
