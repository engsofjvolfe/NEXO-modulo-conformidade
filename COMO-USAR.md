# Como usar este módulo em outro projeto

Referência técnica completa, com a sintaxe exata de cada peça. Para o
que o módulo faz e por que existe, ver [README.md](README.md); pra
ligar o módulo a um projeto, passo a passo, ver [MANUAL.md](MANUAL.md);
pra exemplos de regra sem termo técnico, ver
[GUIA-RAPIDO.md](GUIA-RAPIDO.md).

## Pré-requisito

Precisa de `bash`, `git` e `jq` instalados e disponíveis no terminal.

Funciona com qualquer ferramenta de IA capaz de rodar um comando em
cada momento do trabalho (antes de uma ação, depois dela, no fim de
uma resposta...) e de ler o código de saída e a saída do comando. O
módulo não conhece ferramenta de IA nenhuma: como a ferramenta do
projeto entrega cada dado, e qual comando roda em cada momento, é
configuração do próprio projeto (ver
[decisions/0066](<decisions/0066-projeto-chama-o-modulo-nada-copiado.md>)).

## Instalação

O projeto chama o módulo; nada do módulo é copiado pra dentro do
projeto (ver
[decisions/0066](<decisions/0066-projeto-chama-o-modulo-nada-copiado.md>)).
O módulo fica na pasta dele, em qualquer lugar da máquina.

Passo a passo (arquivo de declaração, `scripts/instalar.sh`, ligação
de cada momento da ferramenta de IA ao gancho, com a variável
`CONFORMIDADE_PROJETO`): [MANUAL.md](MANUAL.md). O módulo nunca faz
essa ligação pelo projeto; `scripts/instalar.sh` só escreve, na
configuração do git do projeto, a chave `conformidade.declaracoes` e o
`core.hooksPath` apontando pros vigias nativos do git, na pasta do
módulo.

O módulo trabalha sempre a partir da pasta principal do repositório,
achada pelo git de qualquer worktree: o arquivo de declaração, a pasta
de estado e a pasta de tarefas são dela, e nada é copiado nem ligado em
cada worktree. A leitura obrigatória feita na worktree onde a sessão
trabalha vale pelo mesmo documento.

Contrato de cada gancho: recebe a entrada da ferramenta na entrada
padrão, como ela vier (lida pelo bloco `chamada` do projeto); bloqueio
é código de saída 2 com o motivo na saída de erro; aviso pra IA sai na
saída padrão, no formato que o projeto declarar pra aquele momento.

Cada bloqueio diz quem o resolve. O que a IA resolve (ler o arquivo
inteiro, ler o documento de que este depende, rodar a revisão) pede
que ela faça o que o motivo diz, sem chegar ao mesmo resultado por
outro caminho. O que só a pessoa resolve (portão, branch protegida,
padrão do projeto sem `resolve=ia`) para o trabalho: nenhuma ação
passa até a próxima mensagem dela (ver
[decisions/0074](<decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)).
O mesmo vale depois de um comando de terminal que já mudou arquivo do
projeto fora da pasta de tarefa: a ação rodou, e só a pessoa decide se
desfaz ou mantém (peça 10).

Os **assistentes** (`assistentes/*.md`: o juiz, a revisão de PR e os
quatro revisores que ela chama, o fiscal de meio de tarefa) são instruções em
texto puro; o projeto os registra na própria ferramenta de IA, cada
um pela consulta `scripts/consulta.sh instrucoes <nome>`, que mostra as
instruções dele com a pasta do módulo na primeira linha. Cada um
declara, na lista `pode:` do topo do arquivo, tudo o que faz (ler e
listar dentro do projeto -- os que listam, também por `git ls-files`,
pra ferramenta sem ação própria de listar (ver
[decisions/0088](<decisions/0088-assistentes-listam-arquivos-pelo-git.md>)) --, a
forma exata de cada comando, quem ele chama); o gancho reconhece o assistente pelo dado `assistente-nome`
ou por ele ter pedido as próprias instruções pela consulta, barra o
resto e, com `saida: permitir` declarado, aprova o que está na lista
(ver
[decisions/0072](<decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>)).
Quando o próprio módulo chama um assistente fora da ferramenta (o vigia
do git chama assim o juiz, peça 13), ele põe a variável
`CONFORMIDADE_ASSISTENTE` com o nome dele; os ganchos que a ferramenta
aberta rodar tratam quem age como esse assistente, e nenhuma frase vale
na sessão dele.

Atualizar o módulo (puxar uma versão nova do repositório dele) passa a
valer sozinho, porque o projeto chama a pasta do módulo. Mover a pasta
do módulo de lugar exige rodar `scripts/instalar.sh` de novo e
atualizar o caminho no arquivo do projeto que chama os ganchos.

Nenhum gancho, assistente ou script deste módulo conhece projeto ou
ferramenta de IA -- tudo que é próprio de cada projeto (ver próxima
seção) é lido da declaração dele, nunca escrito dentro do módulo.

## O que cada projeto precisa configurar, se quiser usar

Fora a peça 12 (sem ela os ganchos não sabem ler a entrada nem onde
guardar o estado, e bloqueiam avisando da configuração faltando), tudo
abaixo é opcional -- sem configurar nada, o módulo não aplica regra
nenhuma: toda regra, inclusive "nunca usar emoji", é declaração do
projeto, e cada peça exige a própria declaração explícita.

- **Lista de leitura manual obrigatória.** Se o projeto quiser que
  certos documentos sejam lidos por inteiro antes de qualquer trabalho
  começar, marque o trecho da lista, dentro do arquivo de declaração,
  com estas duas linhas fixas, cada item entre elas como link markdown
  (caminho relativo ao próprio arquivo de declaração):

  ```markdown
  <!-- conformidade-leitura-obrigatoria-inicio -->
  - [nome-do-documento.md](caminho/pro/documento.md)
  - [outro-documento.md](caminho/pro/outro.md)
  <!-- conformidade-leitura-obrigatoria-fim -->
  ```

  Sem essa marcação, este mecanismo simplesmente não exige nada.

- **Julgamento.** Regra que depende de entendimento (tom do texto,
  termo técnico sem explicação, conteúdo repetido entre documentos)
  nunca vira script: o projeto declara a pergunta (peça 13) e liga, na
  própria ferramenta de IA, o juiz do módulo (`assistentes/juiz.md`)
  nos momentos de edição e de resposta. No commit, o projeto declara o
  comando que roda o juiz (`juiz:`, peça 12) e quem chama é o vigia do
  git, pra todo commit, feito pela IA ou não. O juiz lê as perguntas
  que valem, junta o contexto (o que a tarefa já fez; a cadeia do
  fluxo, por `scripts/cadeia.sh` -- ver
  [decisions/0068](<decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>))
  e responde no formato declarado (peça 12). Como o juiz só lê, as
  travas de leitura deixam passar, e a leitura dele nunca conta como
  da sessão principal (dado `assistente` da peça 12; ver
  [decisions/0067](<decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>)).

- **Configuração local fora do controle de versão.** Se o projeto não
  quiser versionar a própria configuração deste módulo, crie um bloco
  no `.gitignore` do projeto, começando com a linha exata
  `# Ferramentas internas de trabalho desta sessao`, listando cada
  caminho (uma barra `/` no início, sem comentário na mesma linha do
  caminho) -- por exemplo, o arquivo de declaração, a pasta de estado
  e o arquivo que configura a ferramenta de IA. Os caminhos desse
  bloco nunca contam como parte do produto: valem a partir da raiz da
  pasta de trabalho (a principal ou uma worktree), pelo lugar que
  indicam, e um comando de terminal só conta como deles quando todo
  caminho que ele cita fica dentro deles (ver
  [decisions/0082](<decisions/0082-caminho-vale-pelo-lugar-que-indica.md>)). Nada precisa existir em
  cada worktree: o módulo lê a declaração e guarda o estado na pasta
  principal do repositório.

## Pra valer sem brecha: o que o projeto faz

Uma trava é determinística quando dá a mesma resposta pra qualquer forma
da ação, sem depender de reconhecer formas conhecidas. O módulo confere
assim, sozinho:

- pelos vigias do git, em todo commit e todo envio que passa por eles,
  feitos pela IA ou não: a mensagem e o conteúdo do commit
  ([decisions/0089](<decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>)),
  o julgamento do commit, o commit direto em branch protegida, o envio que
  reescreveria uma branch protegida, o rebase dela;
- pelo que mudou de verdade desde a última conferência, depois de cada ação
  e no fim de cada resposta: caminho protegido, branch protegida (aqui e na
  cópia do remoto), commit que não passou pelos vigias, o que a branch de
  integração recebeu, o que fica fora da pasta de tarefa, PR aberto de
  qualquer jeito
  ([decisions/0090](<decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)).

Pra isso, o projeto:

1. **Liga os vigias do git** (`scripts/instalar.sh`). Sem eles, nenhum
   commit passa pelas conferências, e todo commit novo conta como sem elas.
2. **Liga os momentos "depois de cada ação" e "fim de cada resposta"** aos
   ganchos do módulo (`MANUAL.md`, passo 3): é neles que a conferência pelo
   efeito roda.
3. **Faz só a pessoa mandar mensagem pro momento "a pessoa mandou uma
   mensagem".** As frases de liberação e o fim da espera depois de uma
   trava que só a pessoa resolve dependem disso. Se a ferramenta chama esse
   momento também pra mensagem que ninguém digitou (aviso de tarefa
   agendada, de assistente terminando em segundo plano, mensagem de outra
   sessão) e não diz a origem, o projeto desliga, na configuração da
   própria ferramenta, tudo o que gera essas mensagens -- ou, quando cada
   uma é uma ação de nome próprio, barra essas ações com um padrão
   `superficie=acao absoluto=sim` (peça 5). Sem uma das duas, uma mensagem
   automática conta como da pessoa (ver
   [findings.md](<docs/findings.md#2026-12-31-mensagem-que-nao-e-da-pessoa-contava-como-da-pessoa>)).
4. **Declara caminho protegido pro que não pode mudar** (peça 16), nunca um
   padrão de texto (`valor=".*"` na superfície `edicao` confere só o texto
   novo, e uma edição que só apaga passa).

A lista do que roda no terminal (peça 15) continua valendo como trava antes
da ação: o que não está nela não roda.

## Peças genéricas de convenção de projeto

Além do que a seção anterior cobre, o módulo oferece peças
genéricas -- nenhuma delas conhece nome de pasta, nome de documento,
quantidade ou ordem de artefato, frase proibida, ou exemplo de projeto
algum. Toda declaração mora dentro do arquivo de declaração do projeto
(ver peça 1), cada peça dentro do próprio par de comentário HTML --
sem o bloco correspondente, a peça não exige nada. Sintaxe abaixo:
tudo entre `<...>` é preenchido pelo projeto; nada fora disso é valor
sugerido, é parte fixa da sintaxe.

### Peça 1 — arquivo de declaração

Achado pela chave `conformidade.declaracoes` da configuração do git do
projeto (caminho relativo à pasta principal do repositório, ou
absoluto), escrita por
`scripts/instalar.sh` -- a mesma fonte pros ganchos, pros vigias do
git e pros scripts de consulta. Sem a chave, nenhuma peça aciona nada;
o módulo nunca adivinha nome de arquivo nem pasta.

### Peça 2 — artefato, com template de caminho e dependência

```
<!-- conformidade-artefatos-inicio -->
artefato: <id> caminho=<caminho-modelo-com-{escopo}> [depende-de=<id>[,<id>...]] [depende-de-escrita=<id>[,<id>...]] [so-ponteiro=sim [so-ponteiro-estrita=bloqueio]] [ultimo-do-escopo=sim]
artefato: <id> comando=<regex-do-comando> [depende-de=<id>[,<id>...]]
escopo-ignorado: <nome>[,<nome>...]
<!-- conformidade-artefatos-fim -->
```

- `escopo-ignorado:` -- escopo (ex.: uma pasta-molde) que nunca casa
  artefato nenhum; nenhuma peça age sobre ele.
- `fluxo=sim` -- depois de cada leitura do artefato, a sessão
  principal recebe a pergunta "precisa escrever aqui?" (lembrete, sem
  barrar a leitura -- ver
  [decisions/0073](<decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>)).
- Artefato de comando com `depende-de=` -- antes de rodar o comando,
  cada escopo com arquivo alterado (num artefato-catálogo `/**`)
  precisa ter um desses artefatos tocado na sessão.

- `<id>` -- token livre, único dentro do bloco.
- `caminho=` -- relativo à raiz da pasta de trabalho onde o arquivo fica
  (a principal ou uma worktree), qualquer que seja a pasta atual da
  sessão (ver [decisions/0082](<decisions/0082-caminho-vale-pelo-lugar-que-indica.md>));
  exatamente um `{escopo}` (único segmento de caminho
  capturado); pode terminar em `/**` pra declarar um artefato
  "catálogo" (qualquer coisa que não bateu com nenhum template mais
  específico declarado antes dele).
- `comando=` -- alternativa a `caminho=`: artefato sem escopo, casado
  contra o texto de um comando de terminal inteiro (ex.: um script de teste
  isolado).
- `depende-de=` -- lista de outro(s) `<id>` que precisam ter sido
  lidos nesta sessão antes de editar este artefato. Uma leitura vale
  até a conversa ser resumida (ver
  [decisions/0068](<decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>)).
- `depende-de-escrita=` -- mais forte que `depende-de=`: exige que o
  pai tenha sido de fato ESCRITO (escrita ou edição bem-sucedida) nesta
  sessão, não só lido -- pro caso em que a etapa anterior precisa ser
  efetivamente feita, não só revisitada. Os dois campos convivem, em
  ids diferentes da mesma declaração; nenhum substitui o outro.
- `so-ponteiro=sim` -- ver peça 3. `ultimo-do-escopo=sim` -- ver peça
  4.
- Casamento usa ordem de declaração, primeiro-que-bate-vence --
  declare os templates mais específicos antes do(s) catálogo(s) com
  `/**`.

### Peça 3 — ponteiro-só-aponta

Ativada por `so-ponteiro=sim` no artefato (peça 2). Sem
`so-ponteiro-estrita=bloqueio`, vira pergunta de julgamento -- precisa
de um `portao:` (peça 7) com o MESMO `<id>` do artefato; sem esse
portão declarado, bloqueia direto, citando a lacuna de configuração.
Com `so-ponteiro-estrita=bloqueio`, bloqueia direto, sem pergunta.

### Peça 4 — último-da-sequência

Ativada por `ultimo-do-escopo=sim` no artefato (peça 2) -- marca o
`<id>` como o fecho daquele escopo; edição de outro artefato do mesmo
escopo, depois dele já ter sido tocado, bloqueia -- na edição e no
commit; editar de novo o próprio fecho não.

### Peça 5 — padrão exigido ou proibido

```
<!-- conformidade-padroes-inicio -->
padrao: <id> tipo=proibido valor=<regex> superficie=<lista-separada-por-virgula> [caminho=<glob>]
padrao: <id> tipo=exigido-se gatilho=<regex> valor=<regex> superficie=<lista> [caminho=<glob>]
<!-- conformidade-padroes-fim -->
```

- `tipo=proibido` -- viola se o recorte de texto bate `valor=`.
- `tipo=exigido-se` -- viola só se o recorte bate `gatilho=` (a regra
  se aplica) e não bate `valor=` (o conteúdo exigido está ausente).
- `superficie=` -- vocabulário fixo: `edicao` (fragmento novo da
  própria edição), `edicao-nao-versionado` (idem, só em arquivo ainda
  sem nenhum commit), `commit-mensagem` (texto do comando
  `git commit`; no vigia do git, a mensagem inteira como o git vai
  gravar, cortada na linha de tesoura do `git commit -v`, com as linhas
  de comentário), `commit-diff` (conteúdo de cada arquivo staged batendo
  com `caminho=`), `commit-diff-novo` (idem, só arquivo novo no
  commit), `commit-titulo` e `commit-corpo-linha` (só o vigia do git:
  a primeira linha não vazia sem comentário; cada linha depois dela, a
  partir da segunda, sem comentário -- os comentários saem pelo próprio
  git, pelo caractere de `core.commentChar`),
  `esquema-embutido` (bloco de esquema cercado por acento grave
  triplo, linguagem `yaml` ou `json`, parametrizado por `valor=`),
  `comando` (texto de um comando de terminal), `acao` (nome da ação
  da ferramenta -- proíbe ou pede confirmação antes de uma ação),
  `resposta` (texto final da resposta da IA).
- Campos opcionais: `absoluto=sim` (nem `AUTORIZO-TRAVA` libera),
  `resolve=ia` (a IA resolve o bloqueio fazendo o que o motivo pede;
  sem ele, só a pessoa resolve, e nenhuma ação passa até a próxima
  mensagem dela -- ver [decisions/0074](<decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)),
  `motivo="<texto>"` (mensagem mostrada), `acao=perguntar` (só em
  `comando` e `acao`: pergunta à pessoa em vez de bloquear), `ate=<regex>` (só
  em `commit-corpo-linha`: para de checar a partir da linha que bate),
  `ignorar-maiusculas=sim` (vale também pro `ate=`).
- No vigia do git (`scripts/hooks/commit-msg`) valem todos os tipos e
  valores especiais da peça; a recusa usa o `motivo=` e cita a linha do
  corpo que viola. Ali o padrão é só veredito, sem `AUTORIZO-TRAVA`. Ver
  [decisions/0076](<decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).
  O `scripts/hooks/pre-commit` confere do mesmo jeito `commit-diff`,
  `commit-diff-novo`, `esquema-embutido`, `exige-companheiro` e a
  pendência resolvida (peça 9), no que vai mesmo pro commit, em todo
  commit -- ver [decisions/0089](<decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>).
- Valores especiais de `valor=`: `@emoji` (qualquer emoji) e
  `@git-status-limpo` (em `tipo=exigido-se`: nada fora de commit no
  repositório da pasta onde o comando ou a resposta roda).
- `tipo=exigido-apos-comando gatilho=<regex-do-comando> valor=<regex>
  superficie=resposta` -- depois que um comando que bate com
  `gatilho=` roda sem erro, a resposta final daquela vez precisa bater
  com `valor=`; senão é barrada no fim da própria resposta.
- Momento de entrega nunca é reconhecido por palavra da resposta: é o
  comando que abre o PR, com o gatilho ancorado no começo de um pedaço
  do comando. Nele valem a pasta limpa e a etiqueta de entrega (ver
  [decisions/0063](<decisions/0063-entrega-no-pr-com-etiqueta-e-pasta-limpa.md>)):
  `padrao: entrega-com-repositorio-limpo tipo=exigido-se gatilho="(^|[;&|(])[[:space:]]*gh[[:space:]]+pr[[:space:]]+(create|new)\b" valor=@git-status-limpo superficie=comando motivo="..."`
  e
  `padrao: entrega-com-etiqueta tipo=exigido-apos-comando gatilho="(^|[;&|(])[[:space:]]*gh[[:space:]]+pr[[:space:]]+(create|new)\b" valor="<etiqueta>" superficie=resposta motivo="..."`
  (a etiqueta é escolha de cada projeto).
- Tipos a mais: `tipo=citacao-exige-leitura valor=<regex>
  superficie=edicao` (cada trecho do texto novo que bate precisa ter
  sido lido por inteiro nesta sessão, depois do último resumo da
  conversa; vale também o arquivo lido cujo nome inteiro termina com o
  trecho e aparece escrito no texto -- a expressão pode cortar o nome
  num espaço ou numa letra acentuada);
  `tipo=exige-companheiro caminho=<glob> valor=<glob>[,<glob>...]
  superficie=commit-diff` (arquivo que, mudando no commit, exige outro
  mudando junto).
- `caminho=<glob>` -- filtro simples (`*`/`?`), sem `{escopo}`.

### Peça 6 — sincronia de estado

```
<!-- conformidade-sincronia-estado-inicio -->
sincronia: quando=<id-artefato> toca=<caminho-fixo-sem-template> [sinal=<regex>]
<!-- conformidade-sincronia-estado-fim -->
```

Quando o artefato `quando=` (peça 2) transiciona de vazio pra
não-vazio (ou o contrário), exige que `toca=` já tenha sido tocado na
mesma sessão. Sem `sinal=`, "vazio" é "o artefato não existe" (cobre
módulo novo); com `sinal=`, "vazio" é "o recorte relevante do
conteúdo não bate com `sinal=`" (cobre pendência sem item aberto).
Numa edição de trecho, o estado é o do arquivo inteiro, antes e depois
da troca (ver [decisions/0083](<decisions/0083-ultimo-do-escopo-e-sincronia-pelo-arquivo-inteiro.md>)).

### Peça 7 — portão de julgamento, com pergunta e confirmação

```
<!-- conformidade-portoes-julgamento-inicio -->
portao: <id> gatilho=<caminho-modelo-com-{escopo}> pergunta="<texto livre>" confirmacao="<frase exata>" [salvo-se-tocado=<id-de-artefato>[,<id>...]] [gatilho-exceto=<id-de-artefato>[,<id>...]]
portao: <id> gatilho-contagem=<caminho-modelo-com-{escopo}> minimo=<N> pergunta="<texto livre>" confirmacao="<frase exata>"
<!-- conformidade-portoes-julgamento-fim -->
```

- Primeira forma -- tempo de edição, gatilho por caminho (mesma
  gramática de template da peça 2). Segunda forma -- tempo de commit,
  conta arquivos staged batendo o template, por escopo, dispara pra
  escopo com contagem ≥ `minimo=`.
- `salvo-se-tocado=` -- suprime a pergunta se qualquer um desses ids
  de artefato, no mesmo escopo, já foi tocado na sessão.
- `gatilho-exceto=` -- suprime se o caminho concreto também bate com o
  template de algum desses ids de artefato.
- `pergunta=`/`confirmacao=` -- texto livre do projeto; a frase exata
  de `confirmacao=` é o que destrava o bloqueio, numa mensagem sua.
- **Lacuna reconhecida, sem solução mecânica plena:** este portão só
  dispara quando um ARTEFATO É EDITADO (peça 2) -- uma escolha real
  entre alternativas tomada só dentro do código, sem nenhum documento
  tocado no mesmo escopo, nunca aciona a pergunta sozinha (não existe
  forma mecânica de inferir, a partir de um diff de código, se ele
  representa uma escolha real ou só implementação direta de algo já
  decidido -- isso é julgamento). Mitigação recomendada: declare
  também um `portao:` com `gatilho-contagem=` sobre o template de
  caminho do CÓDIGO do módulo (não de documento), `minimo=1`,
  perguntando algo como "alguma escolha real entre alternativas
  aconteceu nesta mudança de código? se sim, existe decisão registrada
  cobrindo?" -- isso faz a pergunta disparar em todo commit que toque
  código, mesmo sem nenhum documento tocado junto, sem precisar
  inferir a resposta sozinho (quem responde continua sendo humano,
  nunca o mecanismo). Ver `concept.md`, Limites reconhecidos, pro
  raciocínio completo.

### Peça 8 — branch protegida, por papel

```
<!-- conformidade-branches-protegidas-inicio -->
branch-protegida: <nome> [papel=integracao|estavel]
<!-- conformidade-branches-protegidas-fim -->
```

- Toda branch protegida (com ou sem papel): nunca reescrita nem apagada
  -- estando nela ou nomeando-a de outra branch: `rebase`,
  `commit --amend`, `reset --hard` e `reset` que leva a branch a outro
  commit, `push` forçado ou que apaga (`-f`, `--force`, `+<ref>`,
  `:<ref>`, `--delete`, `--mirror`), `branch -f`/`-d`/`-D`/`-m`/`-M`/`-c`/`-C`,
  `update-ref`, `checkout -B`, `switch -C`, `worktree add -B`,
  `pull --rebase`, `fetch` forçado, `filter-branch` -- lidos só no pedaço
  git do comando, com apelido do git trocado pelo que ele quer dizer (ver
  [decisions/0062](<decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>)
  e [decisions/0081](<decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>);
  feito de outro jeito, é visto depois, pela ponta da branch aqui e na
  cópia do remoto, comparada com a da última conferência -- ver
  [decisions/0090](<decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)); nunca recebe
  commit direto -- só `merge --no-ff`. Vale também fora da ferramenta de
  IA, nos vigias nativos do git: `pre-push` e `pre-rebase` (reescrita) e
  `pre-commit` (commit direto, decidido pelo estado do git: branch atual
  protegida, já com commit, sem mesclagem em andamento -- ver
  [decisions/0077](<decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>)). O primeiro commit de um repositório passa: sem
  ele, um projeto novo não começa (ver [decisions/0078](<decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>)).
- `papel=integracao` -- a branch onde todo trabalho de tarefa se
  acumula. Acrescenta: merge nela sempre usa `--no-ff`; mesclar exige
  PR já existente (aberto, fechado ou mesclado) com origem em cada branch
  trazida (os argumentos do merge, sem as opções nem o valor delas, como
  `-m "<mensagem>"`); `git worktree add` a partir dela usa a cópia do remoto dela
  em vez da ref local (evita worktree nascer atrasada) -- o remoto
  configurado na própria branch, senão o único remoto que tem cópia dela,
  senão o único remoto do repositório; sem remoto, a ref local é a única
  cópia e nada barra. Nenhum nome de remoto fixo. É também a referência
  do começo de cada tarefa: a trava de versão (`scripts/hooks/pre-commit`)
  pede uma subida de versão por documento por tarefa, nunca por commit,
  e os revisores (`assistentes/revisar-pr.md`) comparam a partir dela, enxergando o
  que ainda não foi pro commit (ver
  [decisions/0064](<decisions/0064-versao-sobe-uma-vez-por-tarefa.md>) e
  [decisions/0065](<decisions/0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md>)).
  Sem nenhuma declarada, os dois usam a branch padrão do remoto,
  escolhido pelo mesmo critério.
- `papel=estavel` -- a branch que só recebe da branch de integração,
  por decisão consciente separada (nunca automática). Acrescenta:
  nunca é base direta de PR.
- Sem nenhuma branch declarada, nenhuma dessas checagens aciona nada
  -- branch de tarefa comum nunca é afetada, com ou sem declaração.
- A frase que libera reescrever/commitar direto numa branch protegida
  é `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>` -- nunca
  `AUTORIZO-TRAVA` (grave demais pra frase genérica). O projeto pode
  declarar outra frase aceita, no mesmo bloco:
  `frase-sobrescrever: <FRASE>`. No vigia do git, a frase libera o
  commit direto que a IA foi fazer naquela sessão, uma vez: o lado da IA
  anota a branch e o commit em que ela está, e o `pre-commit` aceita só
  esse commit, registrando em `overrides.log`. Commit direto feito fora
  da IA é decisão da pessoa, por conta própria.
- Regras de fluxo de git opcionais, no mesmo bloco:
  `pr-exige-revisao: sim` (abrir PR, por `gh pr create` ou `gh pr new`,
  exige a revisão de PR, `assistentes/revisar-pr.md`, registrada na
  branch da pasta onde o PR é aberto, depois da última edição -- ver
  [decisions/0086](<decisions/0086-revisao-de-pr-vale-pra-branch-da-tarefa.md>)) e
  `reescrita-exige-investigacao: regex="<regex>"` (reescrever histórico
  exige, antes, algum comando que bata com a regex já rodado na
  sessão).

### Peça 9 — pendência resolvida vira ponteiro

```
<!-- conformidade-pendencias-resolvidas-inicio -->
pendencia-resolvida: <id> quando=<id-artefato-de-caminho> marcador="<regex-da-linha-de-item-resolvido>"
<!-- conformidade-pendencias-resolvidas-fim -->
```

- `quando=` -- um id já declarado via peça 2 (artefato tipo-caminho --
  o documento de pendências, de módulo ou de raiz).
- `marcador=` -- regex que identifica a linha de um item já resolvido
  (exemplo comum: `^- \[x\]`). Sempre entre aspas se tiver espaço.
- Tempo de commit: toda linha do artefato que bate com `marcador=` no
  conteúdo novo (staged) e não existia, idêntica, no conteúdo antigo
  (HEAD) é um item recém-marcado como resolvido -- essa linha passa
  pela mesma checagem de forma que a peça 3 já usa: "- " sem link
  markdown e mais de 200 caracteres é resumo duplicado, não ponteiro
  curto pra onde a decisão mora de verdade.

### Peça 10 — pasta de trabalho separada (worktree)

```
<!-- conformidade-worktree-inicio -->
worktree: pasta caminho=<pasta, relativa à pasta principal do repositório, onde cada worktree nasce>
worktree: obrigatoria caminho=<glob-da-pasta-de-trabalho>
worktree: antes-de-remover se-existir=<caminho-dentro-da-worktree> comando="<comando>"
<!-- conformidade-worktree-fim -->
```

- `pasta` -- onde `criar-pasta-de-tarefa.sh` cria cada worktree. Sem
  ela, o gancho de criar recusa. A worktree nasce da ponta da branch de
  integração: a cópia do remoto, buscada na hora, quando a branch existe
  lá; senão, a local. Sem de onde nascer, o gancho recusa dizendo o
  caminho dentro das regras: repositório sem commit (o primeiro commit,
  depois a branch de integração a partir dele), branch de integração
  inexistente (como criá-la e enviá-la), remoto que não responde. Nunca
  cria commit nem branch sozinho (ver [decisions/0078](<decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>)).
- `obrigatoria` -- a sessão está numa pasta de tarefa quando a pasta
  atual bate com o glob. Arquivo do projeto (da pasta principal ou de
  qualquer worktree dele) só se escreve dentro da pasta de tarefa da
  sessão: pela ação de escrever ou editar e por redirecionamento no
  terminal, barrados antes (a IA resolve escrevendo dentro dela); e
  qualquer outro jeito de escrever pelo terminal é visto depois do
  comando, pelo que mudou fora de commit nas outras pastas de trabalho,
  e para o trabalho até a pessoa responder. Arquivo fora do projeto (ex.:
  `/tmp`) não é desta regra. Trocar de branch, só dentro de uma pasta que
  bate com o glob. Ver [decisions/0079](<decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>).
- `antes-de-remover` -- ao remover uma worktree, se o arquivo existir
  dentro dela, roda o comando na pasta desse arquivo.
- `remover-pasta-de-tarefa.sh` (o momento em que a ferramenta remove
  uma pasta de tarefa) roda o `antes-de-remover` e remove a worktree pelo
  git, sem forçar: pasta com mudança fora de commit ou arquivo novo
  fica, e o gancho termina com código 1 e o motivo; a branch fica (ver
  [decisions/0085](<decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md>)).

### Peça 11 — lembretes

```
<!-- conformidade-lembretes-inicio -->
lembrete: compactacao texto="<texto>"
lembrete: pos-merge texto="<texto>"
<!-- conformidade-lembretes-fim -->
```

- `compactacao` -- mostrado logo depois de a conversa ser resumida
  automaticamente, junto do aviso de reler o arquivo de instruções.
- `pos-merge` -- mostrado depois de um push na branch de integração ou
  de um `gh pr merge`.

### Peça 12 — chamada: como o projeto chama o módulo

```
<!-- conformidade-chamada-inicio -->
estado: <pasta, relativa à pasta principal do repositório, onde o módulo guarda o que cada sessão leu, editou e autorizou>
campo: <nome do dado> <expressão jq que acha esse dado na entrada que a ferramenta entrega>
acao: <tipo de ação> <nome da ação na ferramenta>[ <outro nome>...]
saida: <momento> <expressão jq que monta a saída, usando $texto>
juiz: <comando que roda o juiz do módulo fora da ferramenta>
<!-- conformidade-chamada-fim -->
```

Única ligação entre a ferramenta de IA do projeto e o módulo -- o
módulo não conhece formato de entrada, nome de ação nem formato de
saída de ferramenta nenhuma.

- `estado:` -- obrigatória; sem ela, todo gancho bloqueia avisando da
  configuração faltando.
- `campo:` -- um por dado que a ferramenta entrega. Nomes de dado do
  módulo: `sessao`, `acao`, `assistente` (preenchido só quando quem
  age é um assistente, nunca a sessão principal), `assistente-nome`
  (nome do assistente do módulo que age: o arquivo dele em
  `assistentes/`, sem `.md`), `assistente-chamado` (o assistente que
  a ação chama), `pasta-atual`,
  `registro-da-conversa`, `comando`, `arquivo`, `conteudo-novo`
  (arquivo inteiro), `trecho-antigo`, `trecho-novo` (edição de
  trecho), `leitura-inicio`, `leitura-limite` (leitura parcial),
  `busca-pasta`, `busca-padrao`, `codigo-de-saida`, `ultima-resposta`,
  `mensagem-da-pessoa`, `nome-da-pasta-de-tarefa`,
  `pasta-de-tarefa-pedida`, `caminho-da-pasta-de-tarefa`,
  `pasta-de-tarefa-atual`, `pr-numero`, `pr-estado`. Dado não
  declarado chega vazio.
- `acao:` -- tipos de ação do módulo: `terminal`, `ler`, `escrever`
  (arquivo inteiro), `editar` (trecho de arquivo), `buscar` (procurar
  texto dentro de arquivos), `listar` (listar arquivos pelo nome),
  `chamar` (chamar outro assistente), `livre` (nenhuma checagem). Ação sem tipo declarado passa só pelas checagens
  que valem pra qualquer ação.
- `saida:` -- momentos: `perguntar` (pedir confirmação à pessoa antes
  da ação, padrão com `acao=perguntar`), `permitir` (aprovar a ação da
  lista `pode:` de um assistente do módulo, quando nada a barrou nem
  pediu confirmação) e o nome de cada gancho que
  avisa algo à IA (`depois-da-acao`,
  `depois-de-entrar-na-pasta-de-tarefa`, `conversa-resumida`,
  `mensagem-da-pessoa`), mais `julgamento-aprovado` e
  `julgamento-bloqueado` (resposta do juiz, peça 13: vale o fim da
  resposta, sem cerca de código, e o motivo é o valor no lugar de
  `$texto` -- ver [decisions/0084](<decisions/0084-resposta-do-juiz-lida-no-fim-sem-cerca.md>)). Sem formato
  declarado, o aviso sai como texto puro, `perguntar` vira bloqueio e
  o juiz responde `aprovado` ou `bloqueado: <motivo>`.
- `juiz:` -- opcional; uma linha de shell, rodada por `bash -c` na
  pasta de trabalho, que recebe na entrada padrão o texto de chamada do
  juiz (`scripts/consulta.sh chamada-do-juiz commit`) com os dados entre
  `<dados>` e `</dados>`, e devolve na saída padrão a resposta final do
  juiz. Recebe no ambiente `CONFORMIDADE_PROJETO` e
  `CONFORMIDADE_ASSISTENTE=juiz`. O módulo não sabe que ferramenta o
  comando abre; limite de tempo, se o projeto quiser, vai no próprio
  comando. Ver [decisions/0080](<decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).
- A pasta de estado só é escrita pelo módulo: escrita ou edição da IA
  dentro dela é sempre barrada.

### Peça 13 — julgamentos por IA

```
<!-- conformidade-julgamentos-inicio -->
julgamento: <id> momento=<edicao|commit|resposta>[,...] pergunta="<texto; resposta sim bloqueia>" [caminho=<glob>] [exceto-caminho=<glob>[,<glob>...]] [contexto=tarefa|cadeia[,...]]
<!-- conformidade-julgamentos-fim -->
```

- Pergunta que só entendimento responde. Quem responde é o juiz do
  módulo (`assistentes/juiz.md`), que o projeto liga na própria
  ferramenta de IA em cada momento: `edicao` (texto novo de uma
  escrita ou edição), `commit` (mensagem e arquivos do commit),
  `resposta` (texto final da resposta da IA). O texto que chama o juiz
  é o de `scripts/consulta.sh chamada-do-juiz <momento>`.
- No `commit`, com `juiz:` declarado (peça 12), quem chama o juiz é o
  vigia do git (`scripts/hooks/commit-msg`), depois dos padrões, pra
  todo commit -- quem reconhece o commit é o próprio git. O commit que
  termina uma mesclagem não é julgado. Resposta que não é a de aprovado,
  ou juiz que não responde, barra o commit. Ligar o verificador da
  ferramenta no commit deixa de ser preciso: ele pode receber comando
  que não é commit (o juiz aprova sem julgar). Ver [decisions/0080](<decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).
- `caminho=`/`exceto-caminho=` -- onde a pergunta vale, relativo à
  raiz da pasta de trabalho.
- `contexto=tarefa` -- o juiz olha o que a tarefa já fez (git, desde o
  começo da tarefa); `contexto=cadeia` -- o juiz lê os documentos de
  que o arquivo depende (`scripts/cadeia.sh`).

### Peça 14 — gabaritos de texto, por momento

```
<!-- conformidade-gabaritos-inicio -->
gabarito: <momento> caminho=<arquivo do projeto> [secao="<regex>"]
<!-- conformidade-gabaritos-fim -->
```

- `momento` -- vocabulário fixo: `commit` (mensagem de commit) ou `pr`
  (corpo do PR).
- `caminho=` -- arquivo do projeto, relativo à pasta principal do
  repositório, ou absoluto; pode ficar fora do controle de versão. O
  módulo não guarda gabarito nenhum.
- Antes de `git commit` e de `gh pr create` (ou `gh pr new`), com gabarito declarado pro
  momento: o arquivo precisa existir e ter sido lido por inteiro nesta
  sessão (vale até a conversa ser resumida); senão bloqueia (liberável
  com `AUTORIZO-TRAVA`).
- `secao=` -- regex que reconhece, no gabarito, as linhas de título de
  seção; cada uma precisa aparecer, literal, no texto do momento: a
  mensagem (texto do comando) no commit, o corpo (`--body "..."` ou
  `--body-file <arquivo>`) no PR. Sem `secao=`, só a leitura é
  exigida.
- Sem gabarito declarado pro momento, nada é exigido -- nem corpo de
  PR. Ver
  [decisions/0070](<decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>).

### Peça 15 — comandos permitidos no terminal

```
<!-- conformidade-terminal-permitido-inicio -->
permitido: <forma>
<!-- conformidade-terminal-permitido-fim -->
```

- Forma: palavras; `<valor>` = uma palavra que não começa com `-`;
  `<resto>` (só no fim) = qualquer palavra até o fim, nenhuma
  inclusive; palavra com `*` ou `?` = curinga. Exemplo: `permitido: git
  status`, `permitido: git diff <resto>`, `permitido: */gradlew
  <resto>`.
- Declarado o bloco, cada programa que um comando roda precisa bater
  com uma forma: todo pedaço separado por `;`, `&`, `|`, `&&`, `||`,
  quebra de linha, parênteses, crase ou substituição de comando,
  inclusive dentro de aspas duplas. Separador dentro de aspas, ou
  escapado, não separa; corpo de here-document não é comando;
  atribuição de variável no começo e palavra reservada do shell (`if`,
  `then`, `do`, `for`, `done`, `fi` e parecidas) não contam.
- Nenhum pedaço escreve arquivo do projeto por redirecionamento:
  escrever arquivo do projeto é ação de edição, com as travas dela.
  Fora do projeto (por exemplo, `/tmp`), passa. "Do projeto" é qualquer
  pasta de trabalho do repositório: a principal ou qualquer worktree.
- Vale pra sessão principal e pra assistente do projeto; assistente do
  módulo segue a própria lista `pode:`. Comando fora da lista é
  barrado (liberável com `AUTORIZO-TRAVA`); a IA tenta com um da lista.
- Programa que roda outro (`env`, `bash -c`, `xargs`, `timeout`)
  declarado com `<resto>` libera o que vier depois dele.
- Sem o bloco, nada muda. Ver [decisions/0074](<decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>).

### Peça 16 — caminhos protegidos

```
<!-- conformidade-protegidos-inicio -->
protegido: <caminho>
<!-- conformidade-protegidos-fim -->
```

- Caminho absoluto, com `~`, ou relativo à pasta principal do projeto;
  arquivo ou pasta (vale tudo dentro). Exemplo: o arquivo que liga a
  ferramenta de IA aos ganchos, a pasta de assistentes dela.
- A IA nunca escreve, nunca edita e nunca cita no terminal um caminho
  protegido -- nem em código entre aspas, nem como destino de
  redirecionamento. Ler pela ação de leitura continua valendo. Só a
  pessoa decide: a trava para o trabalho até a próxima mensagem dela.
- O módulo protege sempre, sem declaração: a própria pasta (salvo quando
  o módulo é o projeto, ou um fica dentro do outro), o arquivo de
  declaração do projeto, e a configuração e os vigias do git do
  projeto.
- Pular ou desligar as conferências do git também é sempre da pessoa:
  `--no-verify` em qualquer abreviação que o git aceita (e `-n` no
  commit), `core.hooksPath` ou `conformidade.*` em `git config`, em
  linha (`-c`, `--config-env`), por variável de ambiente ou num arquivo
  incluído (`include.path`, `includeIf.<condição>.path`), e apelido do
  git que faz qualquer uma dessas coisas -- usado, definido em linha ou
  com `git config alias.<nome>` (ver
  [decisions/0081](<decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>)).
- O caminho vale pelo lugar que indica: todo destino de redirecionamento
  e o nome partido por aspas ou barra invertida, que o shell junta (ver
  [decisions/0082](<decisions/0082-caminho-vale-pelo-lugar-que-indica.md>)).
- Depois de cada ação e no fim de cada resposta, o conteúdo de cada
  caminho protegido é comparado com o da última conferência: mudou de
  qualquer jeito, o trabalho para até a pessoa responder (ver
  [decisions/0090](<decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)).
- Ver [decisions/0075](<decisions/0075-regras-protegidas-e-conferencias-do-git.md>).

### Peça 17 — fluxograma, caixa a caixa

O fluxograma do projeto, uma caixa por linha, em fila ou em ramos. A IA
só faz o que as caixas já alcançadas declaram; todo o resto é barrado antes de acontecer, e só a pessoa libera.
Pular uma caixa é da pessoa, e a pessoa vê o resultado de cada portão. O
projeto liga o script da peça à ferramenta de IA. Ver [decisions/0091](<decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>).

**Como ligar.** No arquivo que configura a ferramenta de IA do projeto,
em cada momento, rode o script da peça com a entrada da ferramenta na
entrada padrão e o arquivo de regras na variável `FLUXOGRAMA_REGRAS`:

```
FLUXOGRAMA_REGRAS="/caminho/do/arquivo-de-regras.md" bash /caminho/do/modulo/fluxograma/fluxograma.sh <momento>
```

| Momento da ferramenta | `<momento>` |
|---|---|
| Antes de cada ação da IA | `antes-da-acao` |
| Depois de cada ação da IA | `depois-da-acao` |
| A pessoa mandou uma mensagem | `mensagem-da-pessoa` |
| Fim de cada resposta | `fim-da-resposta` |
| Conversa resumida pela ferramenta | `conversa-resumida` |
| Linha de status | `linha-de-status` |

Código de saída 2 é ação (ou resposta) barrada, com o motivo na saída de
erro; aviso pra IA sai na saída padrão. Pra consultar, de dentro da pasta
de trabalho: `fluxograma.sh estado` (o fluxograma da branch, uma linha por
caixa -- `<n>. <caixa> -- <aberta|atual|cumprida|pulada>`, com a hora e a
prova --, e o histórico; só lê) e `fluxograma.sh vocabulario` (as ações e
verificações que dá pra usar, cada uma com o alvo que pede).

**O bloco**, no arquivo de regras:

```
<!-- conformidade-fluxograma-inicio -->
estado: <pasta, relativa à pasta principal do repositório do arquivo de regras>
campo: <dado> <expressão jq que acha o dado na entrada da ferramenta>
acao: <tipo> <nome da ação na ferramenta>[ <outro nome>...]
saida: <momento> <expressão jq que monta o aviso, usando $texto>
caixa: <id> [faz=<ação>[:<alvo>][,...]] [cumprida=<verificação>[:<alvo>][,...]] [pergunta="<texto>"] [depois=<caixa>[,...]]
<!-- conformidade-fluxograma-fim -->
```

- `estado:` -- obrigatória: onde a peça guarda o progresso de cada branch
  e o que cada sessão leu. Escrever ali ou no arquivo de regras é barrado
  sempre, e espera a pessoa.
- `campo:` -- dados: `sessao`, `acao` (nome da ação), `assistente`
  (preenchido só quando quem age é um assistente; a resposta dele não
  precisa das linhas do fluxograma), `pasta-atual`, `arquivo`,
  `leitura-inicio` e `leitura-limite` (leitura de um pedaço),
  `busca-pasta`, `comando`, `codigo-de-saida`, `mensagem-da-pessoa`,
  `ultima-resposta`. Dado não declarado chega vazio; `rodou` usa o
  `codigo-de-saida`. A mensagem da pessoa é a que `mensagem-da-pessoa`
  devolve: a expressão pode escolher pela origem que a ferramenta informa
  (`select(.<origem> == "<da pessoa>") | .<texto>`); sem mensagem, nada
  muda -- nem a espera acaba, nem frase vale.
- `acao:` -- tipos: `ler`, `buscar`, `listar`, `escrever` (arquivo
  inteiro), `editar` (trecho), `terminal`. Ação sem tipo declarado só é
  reconhecida pelo nome (ação `acao`).
- `saida:` -- momentos com aviso: `depois-da-acao`, `mensagem-da-pessoa`,
  `conversa-resumida`. Sem formato, o aviso sai como texto puro.
- Ligada sem `FLUXOGRAMA_REGRAS`, sem o arquivo, sem `estado:` ou sem os
  campos `acao`, `mensagem-da-pessoa` e `ultima-resposta`, a peça barra
  toda ação, dizendo o que falta. Sem nenhuma `caixa:`, toda ação passa.
- `<id>` -- nome da caixa, único no bloco: é o nome que aparece pra pessoa
  e nas frases. Toda caixa tem `cumprida=`, `pergunta=` ou os dois.
- `depois=` -- de quais caixas, declaradas antes dela, a caixa depende;
  sem `depois=`, da caixa anterior; com `depois=` vazio, de nenhuma. Duas
  caixas que dependem da mesma formam ramos; uma caixa que depende das
  duas junta os ramos.
- **Alvos** -- caminho relativo à raiz da pasta de trabalho, com `*` (um
  nível) e `**` (qualquer profundidade); nome de branch, do mesmo jeito;
  comando entre aspas, numa forma palavra por palavra, com `*` valendo uma
  palavra e `...` no fim valendo qualquer resto.
- **Vocabulário** -- cada ação e cada verificação é uma unidade da peça,
  descrita no próprio comentário; a lista, sempre atual, sai de
  `fluxograma.sh vocabulario`. Uma unidade nova entra como um arquivo a
  mais: a ação diz o que julga antes de rodar e o que observa depois
  (arquivos, commits, PRs), e a verificação, se vale e se continua
  conferida depois de a caixa passar; a unidade que não leva alvo diz isso
  (a consulta mostra "Não leva alvo."), e a caixa que declara alvo pra ela
  é erro de configuração.
- `faz=` -- o que a IA pode fazer nesta caixa e nas que dependem dela. O
  comando é lido como o shell lê: texto entre aspas é uma palavra só, com
  as quebras de linha dele (a mensagem de commit com título e tópicos, por
  exemplo); barra invertida no fim da linha junta as linhas; quebra de
  linha fora de aspas separa comandos; comentário (de `#` no começo de uma
  palavra até o fim da linha) fica de fora. Num comando composto, cada pedaço
  precisa estar declarado; comando com substituição de comando, subshell,
  here-document, variável antes do programa, palavra reservada do shell no
  começo ou programa escrito com expansão conta como não reconhecido.
  Antes de cada ação:
  - declarada numa caixa já alcançada: passa;
  - declarada só numa caixa ainda não alcançada: barrada, com as caixas
    atuais e o que falta em cada uma; a IA faz o que falta, ou, se acha
    que uma caixa não se aplica, para e explica o motivo à pessoa; quando
    o que falta em cada caixa atual é só a confirmação da pessoa, nenhuma
    ação passa até a mensagem dela;
  - declarada em caixa nenhuma: fora do fluxo, e nenhuma ação passa até a
    mensagem da pessoa.

  As consultas da peça passam sempre: o script (pelo arquivo real, mesmo
  por atalho) seguido de `estado` ou `vocabulario`, ou o interpretador que
  roda a peça antes dele.
- **Depois de cada ação e no fim de cada resposta** -- a peça compara o
  projeto com o da última conferência: mudança que nenhuma caixa já
  alcançada permite (um arquivo escrito por um programa que rodou, um
  commit, um PR) para o trabalho até a pessoa responder, contada uma vez.
  Os fatos vêm da pasta de trabalho onde a IA está e da branch dela (o
  lugar); quando o lugar muda, o de antes é comparado com ele mesmo, se a
  pasta dele ainda existe na mesma branch, e o novo começa do zero.
- **O que chega do remoto** -- não é trabalho da tarefa: o commit que, na
  primeira vez que a peça o vê, já está numa referência do remoto e foi
  feito antes da última vez que ela olhou o lugar (um `git pull`, por
  exemplo) não conta como commit feito, e o arquivo que ele mudou se
  compara com a versão dele. Commit feito e enviado na mesma ação é do
  trabalho. Fechar ou mesclar um PR não é abrir.
- `cumprida=` -- verificações, todas valendo. Cada verificação recebe o
  alvo e o momento em que a caixa ficou atual; a de algo que acontece (um
  comando que rodou) conta a última vez que aconteceu desde então. A
  verificação que continua conferida depois de a caixa passar (a do
  comando que rodou) reabre a caixa, e as que dependem dela, quando deixa
  de valer: os testes rodam de novo e falham, por exemplo.
- `pergunta=` -- a caixa pede a confirmação da pessoa, com
  `CONFIRMO-CAIXA:`, enquanto ela é atual; o texto é o que a IA pergunta à
  pessoa.
- **Caixas atuais** -- cada caixa aberta cujas caixas de que depende estão
  resolvidas (cumpridas ou puladas). A
  passagem é conferida antes e depois de cada ação, a cada mensagem da
  pessoa e no fim de cada resposta, caixa por caixa a partir da atual, e
  fica registrada com a hora e a prova.
- **Voltar atrás** -- mudança no que é de caixas já alcançadas: se uma delas
  é atual, conta pra ela, e nada reabre; senão, a mais adiantada delas (a
  que nenhuma outra da lista depende) e todas as que dependem dela voltam a
  abertas: o que continua valendo passa de novo sozinho, e o resto --
  comando, confirmação, pulo -- é pedido de novo. Leitura nunca reabre.
- **Andamento** -- o progresso das caixas, por branch; continua depois de
  um resumo da conversa e numa sessão nova. A sessão segue o andamento em
  que está até ele terminar, mesmo numa pasta de outra branch ou depois de
  a pasta da tarefa ser removida: as caixas do fim (limpeza, atualizar a
  branch de integração) fecham ali e aparecem na resposta. Terminado, a
  sessão passa, na mensagem seguinte da pessoa, a seguir o andamento da
  branch da pasta; sessão nova começa nele. O ponto de partida é o commit em
  que o fluxograma viu a branch pela primeira vez; com a história da branch
  reescrita sem esse commit (conferida na pasta da própria branch), ou com
  outras caixas ou outra ordem declaradas, o fluxograma recomeça.
- **Frases da pessoa**, na mensagem do momento `mensagem-da-pessoa`, cada
  uma no começo de uma linha (espaços antes não contam):
  `AUTORIZO-PULAR-CAIXA: <caixa>` pula uma caixa atual;
  `CONFIRMO-CAIXA: <caixa>` confirma uma caixa atual;
  `AUTORIZO-FLUXO: <motivo>` libera a última ação que a peça barrou -- a
  mesma ação: o mesmo nome de ação, arquivo e comando --, uma vez, e as
  caixas ficam como estão; o motivo precisa ter conteúdo de verdade (não
  vazio, não reticências, não o texto de exemplo `<motivo>`). Todas as
  linhas com frase valem, na ordem da mensagem, cada uma contra as caixas
  como ficaram depois da anterior, e cada uma dá um aviso pra IA: o que fez
  ou por que não valeu (caixa que não é atual, motivo sem conteúdo). Frase
  em outro lugar da linha ("não AUTORIZO-PULAR-CAIXA: x") não vale, e o
  aviso diz isso.
- **O que a pessoa vê** -- toda resposta em que uma caixa mudou de estado,
  ou uma ação foi barrada, traz as linhas que a peça dá, literais:
  `Fluxograma -- <caixa>: <resultado> (<prova ou o que falta>)`, com
  resultado `cumprida`, `pulada pela pessoa`, `reaberta` ou `barrou`, e
  `Fluxograma -- fora do fluxo: <ação> (barrou)`. Sem elas, a resposta é
  barrada no fim, e a IA as escreve; a linha que já apareceu numa resposta
  barrada desta vez conta como mostrada. `fluxograma.sh estado`
  mostra o fluxograma inteiro e, uma linha cada, os andamentos de outras
  branches que uma sessão segue e ainda têm caixa aberta;
  `fluxograma.sh linha-de-status`, as caixas atuais.
- **O que a IA recebe** -- aviso das caixas atuais, do que falta em cada
  uma e do que elas podem fazer, a cada mensagem da pessoa, depois do resumo da conversa e
  depois de cada ação que mudou a posição.
- Cada verificação confere um fato: um arquivo que mudou quase nada conta
  como mudado.
- Um programa que a caixa deixa rodar age com os poderes de quem roda a
  ferramenta de IA; o que ele escreve fora do que as caixas alcançadas
  permitem para o trabalho logo depois dele. Rodar a ferramenta isolada
  (contêiner ou usuário do sistema à parte) é o que impede o programa de
  mexer na pasta de estado da peça.

Exemplo inventado -- desenho antes do código, testes rodando com sucesso,
teste à mão confirmado pela pessoa, commit no fim:

```
<!-- conformidade-fluxograma-inicio -->
estado: .fluxograma-estado
campo: sessao .session_id
campo: acao .action
campo: pasta-atual .cwd
campo: arquivo .input.path
campo: comando .input.command
campo: codigo-de-saida .result.exit_code
campo: mensagem-da-pessoa .prompt
campo: ultima-resposta .last_message
acao: ler read_file
acao: escrever write_file
acao: terminal run_command
caixa: desenho faz=ler:**,escrever:docs/desenho.md cumprida=mudou:docs/desenho.md
caixa: codigo faz=escrever:src/**,rodar:"make teste" cumprida=mudou:src/**,rodou:"make teste"
caixa: teste-a-mao pergunta="Você testou à mão e funcionou?"
caixa: commit faz=rodar:"git add ...",commit cumprida=limpo
<!-- conformidade-fluxograma-fim -->
```

Os nomes à direita de `campo:` e `acao:` são só exemplo: troque pelos que
a documentação da ferramenta de IA usa. Aqui, ler qualquer arquivo vale
desde a primeira caixa; escrever código antes de mudar o desenho é
barrado; a caixa `codigo` só passa com os testes rodando com sucesso
depois de entrar nela; o commit espera a pessoa confirmar o teste à mão;
escrever qualquer arquivo que nenhuma caixa declara é barrado e espera a
pessoa; e mexer no código depois disso reabre `codigo`, `teste-a-mao` e
`commit`.

Condição que marca o fim do trabalho da caixa evita reabertura à toa:
`cumprida=mudou:src/**` sozinha passa no primeiro arquivo, e cada mudança
seguinte reabre as caixas depois dela, pedindo de novo cada pulo e cada
confirmação; com `rodou:"make teste"` junto, a caixa só passa quando o
código está pronto pra ser testado.

## Prática recomendada, fora do que o módulo checa sozinho

Nem toda regra de um projeto dá pra virar checagem automática -- regra
que depende de entendimento ou opinião continua exigindo conferência
humana (ver [O que este módulo nunca decide sozinho](#o-que-este-módulo-nunca-decide-sozinho)
abaixo). Uma prática que ajuda a não perder essa parte de vista:
manter, no próprio projeto (nunca dentro deste módulo -- ver
[Instalação](#instalação) acima, nenhum arquivo daqui cita nome de
projeto nenhum), um documento-checklist cruzando cada regra do arquivo
de instruções do projeto contra o mecanismo real que a aplica
(gancho, ou "nenhum -- checagem manual"), servindo de prova de
cobertura, não de narrativa. Formato sugerido: uma linha por regra (ou
faixa de linhas) do arquivo de instruções, uma coluna com o
script/gancho que a aplica, uma coluna "checagem manual" pra regra sem
solução automática possível.

## O que este módulo nunca decide sozinho

Toda checagem que depende de julgamento (não dá pra confirmar como
fato puro) devolve uma pergunta explícita, nunca decide por conta
própria. A responsabilidade pelo resultado final continua sempre de
quem conduz o trabalho, nunca da ferramenta.

## Licença

Ver [README.md, Licença](README.md#licença).
