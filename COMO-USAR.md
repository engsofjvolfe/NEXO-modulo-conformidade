# Como usar este módulo em outro projeto

Guia curto de instalação. Para o que o módulo faz e por que existe,
ver [README.md](README.md). Pra configurar sem termo técnico, em
linguagem simples, ver [GUIA-RAPIDO.md](GUIA-RAPIDO.md) -- este
documento aqui é a referência técnica completa, com a sintaxe exata de
cada peça.

## Pré-requisito

Feito especificamente pro [Claude Code](https://claude.com/product/claude-code)
(CLI ou extensão VSCode/JetBrains) -- os scripts de trava são shell
comum (`bash`, `jq`), mas o jeito de ligá-los a cada momento do
trabalho (leitura de arquivo, edição, fim da resposta, etc.) usa o
sistema de "ganchos" (hooks) que só essa ferramenta reconhece. Adaptar
pra outra ferramenta de IA é possível em princípio -- os scripts em si
não dependem do Claude Code pra rodar -- mas não é testado nem
documentado aqui.

Precisa de `bash` e `jq` instalados e disponíveis no terminal.

`scripts/instalar.sh` (ver [Instalação](#instalação) abaixo) só foi
testado no Windows (usa PowerShell pra criar o atalho de pasta) --
funciona a partir do Git Bash. Em Linux/Mac, o mesmo resultado se
consegue trocando o comando de criação de atalho por `ln -s` (link
simbólico -- recurso equivalente, sem exigir privilégio especial nesses
sistemas), mas isso ainda não está automatizado neste script.

## Instalação

Dois passos, sem precisar editar nada dentro dos arquivos copiados:

1. Copiar este repositório inteiro pra dentro do projeto que vai
   usá-lo, em QUALQUER caminho -- não existe caminho fixo nem
   convenção obrigatória (não precisa, por exemplo, existir uma pasta
   `modulos/` no projeto de destino). O nome da pasta copiada também é
   livre.
2. Da RAIZ do projeto hospedeiro (não de dentro da pasta copiada),
   rodar, uma única vez, apontando pro script já copiado -- por
   exemplo, se copiado pra `ferramentas/conformidade/`:

   ```
   ferramentas/conformidade/scripts/instalar.sh
   ```

   Esse comando descobre e grava onde a pasta foi colocada (arquivo
   `.claude/conformidade-caminho`), cria dois atalhos de pasta na raiz
   do projeto (`.claude/hooks`, `.claude/agents`, apontando pro
   conteúdo real dentro da pasta copiada -- editar um edita o outro,
   sempre), copia o que não pode ser atalho de pasta
   (`.claude/settings.json`, `.claude/skills/revisar-pr`,
   `.github/pull_request_template.md`, `.vale.ini`/`.vale/styles`,
   `scripts/`), e liga os vigias nativos do git (`core.hooksPath`).
   Não precisa de privilégio de administrador.

Depois deste único comando, qualquer atualização (puxando uma versão
nova do repositório) passa a valer sozinha, a cada início de uma
sessão nova do Claude Code -- nunca precisa rodar o comando de novo,
nem copiar nada à mão outra vez. Mover a pasta de lugar depois exige
rodar `scripts/instalar.sh` de novo (o comando não substitui atalho de
pasta já existente apontando pro lugar antigo -- remova
`.claude/hooks`/`.claude/agents` à mão antes de instalar de novo, se
for esse o caso).

Nenhum arquivo deste módulo cita o nome de nenhum projeto específico --
tudo que precisa de dado próprio de cada projeto (ver próxima seção) é
lido de fora, nunca escrito dentro do código deste módulo.

**Uso sem cópia.** O projeto também pode chamar os ganchos direto da
pasta do módulo, sem copiar nada pra dentro dele: o `settings.json` do
projeto aponta cada gancho pro caminho real em
`<pasta-do-modulo>/.claude/hooks/`, e o marcador
`.claude/conformidade-caminho` diz onde o módulo está. Do lado do
projeto ficam só configuração local, fora do controle de versão dele:
o marcador, `.claude/instrucoes-caminho`, o arquivo de declaração e o
`settings.json`. Assistentes de revisão e ganchos nativos do git acham
a biblioteca do módulo pelo marcador. Nesse modo, não ligue
`session_start_sync_modulo.sh` -- ele copia arquivos do módulo pra
dentro do projeto.

## O que cada projeto precisa configurar, se quiser usar

Tudo abaixo é opcional -- sem configurar nada, o módulo não aplica
regra nenhuma: toda regra, inclusive "nunca usar emoji", é declaração
do projeto. Leitura obrigatória e as onze peças genéricas da seção
seguinte exigem, cada uma, a própria declaração explícita -- sem
declaração, nenhuma delas exige nada.

- **Arquivo de instruções do projeto hospedeiro.** Pré-requisito de
  tudo o resto desta seção e da seção seguinte: crie
  `.claude/instrucoes-caminho`, uma linha só, com o caminho relativo à
  raiz do projeto até o arquivo de instruções (`CLAUDE.md`, ou
  qualquer outro nome/pasta escolhido pelo projeto):

  ```
  CLAUDE.md
  ```

  Sem esse marcador, nenhum mecanismo que dependa dele aciona nada --
  este módulo nunca adivinha nome de arquivo nem pasta.

- **Lista de leitura manual obrigatória.** Se o projeto quiser que
  certos documentos sejam lidos por inteiro antes de qualquer trabalho
  começar, marque o trecho da lista, dentro do arquivo de instruções
  apontado pelo marcador acima, com estas duas linhas fixas, cada item
  entre elas como link markdown:

  ```markdown
  <!-- conformidade-leitura-obrigatoria-inicio -->
  - [nome-do-documento.md](caminho/pro/documento.md)
  - [outro-documento.md](caminho/pro/outro.md)
  <!-- conformidade-leitura-obrigatoria-fim -->
  ```

  Sem essa marcação, este mecanismo simplesmente não exige nada.

- **Ferramentas internas fora do controle de versão.** Se o projeto
  não quiser versionar este conteúdo junto do código do produto, crie
  um bloco no `.gitignore` do projeto, começando com a linha exata
  `# Ferramentas internas de trabalho desta sessao`, listando cada
  caminho (uma barra `/` no início, sem comentário na mesma linha do
  caminho). Sem esse bloco, os caminhos citados ali (`.claude/hooks`,
  `.claude/agents`, entre outros) contam sempre como parte comum do
  projeto -- não isentos de nenhuma regra. Bloco pronto pra copiar
  (cobre tudo que `scripts/instalar.sh` cria, copia ou grava --
  ajustar `<caminho-onde-copiei>` pro caminho real escolhido no passo
  1 da instalação):

  ```gitignore
  # Ferramentas internas de trabalho desta sessao
  /.claude/agents/
  /.claude/hooks/
  /.claude/settings.json
  /.claude/conformidade-caminho
  /.claude/skills/
  /.github/
  /.vale.ini
  /.vale/
  /scripts/
  /<caminho-onde-copiei>/
  ```

  Ajuste o caminho de `.github/` e `.vale.ini`/`.vale/` se o projeto já
  tiver conteúdo próprio nessas pastas, sem relação com este conteúdo
  -- nesse caso, versione a pasta normalmente e ignore só o arquivo
  específico que foi copiado.

- **Modelo de corpo de PR.** `dispatch_pretooluse.sh` (seção 3c)
  confere se o corpo de `gh pr create` (`--body "..."` ou
  `--body-file <arquivo>`) contém cada título `## ` do modelo de PR do
  próprio projeto (`.github/pull_request_template.md`, convenção do
  GitHub). Sem esse arquivo, não há o que conferir.

- **Julgamento.** Regra que depende de entendimento (tom do texto,
  termo técnico sem explicação, conteúdo repetido entre documentos)
  nunca vira script. O projeto liga, no próprio `settings.json`, um
  gancho tipo `agent` por pergunta, curto, que olha só o pedaço que
  recebe (a edição, ou a última resposta) e responde `{"ok": true}` ou
  `{"ok": false, "reason": "..."}`. A pergunta é regra do projeto --
  nenhuma mora no modelo de configuração deste módulo.

## Onze peças genéricas de convenção de projeto

Além do que a seção anterior cobre, o módulo oferece onze peças
genéricas -- nenhuma delas conhece nome de pasta, nome de documento,
quantidade ou ordem de artefato, frase proibida, ou exemplo de projeto
algum. Toda declaração mora dentro do arquivo de instruções apontado
pelo marcador `.claude/instrucoes-caminho` (ver seção anterior), cada
peça dentro do próprio par de comentário HTML -- sem o marcador, ou
sem o bloco correspondente, a peça não exige nada. Sintaxe abaixo:
tudo entre `<...>` é preenchido pelo projeto; nada fora disso é valor
sugerido, é parte fixa da sintaxe.

### Peça 1 — arquivo de instruções

Coberta na seção anterior (`.claude/instrucoes-caminho`), raiz de
todas as outras.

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
- `fluxo=sim` -- ler o artefato pergunta se precisa escrever ali
  (liberado com `AUTORIZO-TRAVA`).
- Artefato de comando com `depende-de=` -- antes de rodar o comando,
  cada escopo com arquivo alterado (num artefato-catálogo `/**`)
  precisa ter um desses artefatos tocado na sessão.

- `<id>` -- token livre, único dentro do bloco.
- `caminho=` -- exatamente um `{escopo}` (único segmento de caminho
  capturado); pode terminar em `/**` pra declarar um artefato
  "catálogo" (qualquer coisa que não bateu com nenhum template mais
  específico declarado antes dele).
- `comando=` -- alternativa a `caminho=`: artefato sem escopo, casado
  contra o texto de um comando `Bash` inteiro (ex.: um script de teste
  isolado).
- `depende-de=` -- lista de outro(s) `<id>` que precisam de leitura
  fresca antes de editar este artefato.
- `depende-de-escrita=` -- mais forte que `depende-de=`: exige que o
  pai tenha sido de fato ESCRITO (Write/Edit bem-sucedido) nesta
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
`<id>` como o fecho daquele escopo; qualquer outra edição no mesmo
escopo, depois dele já ter sido tocado, bloqueia.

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
  `git commit`), `commit-diff` (conteúdo de cada arquivo staged batendo
  com `caminho=`), `commit-diff-novo` (idem, só arquivo novo no
  commit), `commit-titulo` e `commit-corpo-linha` (só o gancho nativo
  do git: primeira linha da mensagem; cada linha do corpo),
  `esquema-embutido` (bloco de esquema cercado por acento grave
  triplo, linguagem `yaml` ou `json`, parametrizado por `valor=`),
  `comando` (texto de um comando de terminal), `resposta` (texto final
  da resposta da IA).
- Campos opcionais: `absoluto=sim` (nem `AUTORIZO-TRAVA` libera),
  `motivo="<texto>"` (mensagem mostrada), `acao=perguntar` (só em
  `comando`: pergunta à pessoa em vez de bloquear), `ate=<regex>` (só
  em `commit-corpo-linha`: para de checar a partir da linha que bate),
  `ignorar-maiusculas=sim`.
- Valores especiais de `valor=`: `@emoji` (qualquer emoji) e
  `@git-status-limpo` (em `tipo=exigido-se`: nada fora de commit no
  repositório).
- Tipos a mais: `tipo=citacao-exige-leitura valor=<regex>
  superficie=edicao` (cada trecho do texto novo que bate precisa ter
  sido lido por inteiro, de forma fresca, nesta sessão);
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

- Toda branch protegida (com ou sem papel): nunca reescrita (`rebase`,
  `commit --amend`, `reset --hard`, `push --force`), nunca recebe
  commit direto -- só `merge --no-ff`. Vale também fora do Claude Code,
  nos ganchos nativos do git (`scripts/hooks/pre-push`, `pre-rebase`).
- `papel=integracao` -- a branch onde todo trabalho de tarefa se
  acumula. Acrescenta: merge nela sempre usa `--no-ff`; mesclar exige
  PR já existente (aberto, fechado ou mesclado) com origem na branch
  trazida; `git worktree add` a partir dela usa `origin/<nome>` em vez
  da ref local (evita worktree nascer atrasada).
- `papel=estavel` -- a branch que só recebe da branch de integração,
  por decisão consciente separada (nunca automática). Acrescenta:
  nunca é base direta de PR.
- Sem nenhuma branch declarada, nenhuma dessas checagens aciona nada
  -- branch de tarefa comum nunca é afetada, com ou sem declaração.
- A frase que libera reescrever/commitar direto numa branch protegida
  é `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>` -- nunca
  `AUTORIZO-TRAVA` (grave demais pra frase genérica). O projeto pode
  declarar outra frase aceita, no mesmo bloco:
  `frase-sobrescrever: <FRASE>`.
- Regras de fluxo de git opcionais, no mesmo bloco:
  `pr-exige-revisao: sim` (abrir PR exige `/revisar-pr` registrado
  depois da última edição) e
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
worktree: obrigatoria caminho=<glob-da-pasta-de-trabalho>
worktree: antes-de-remover se-existir=<caminho-dentro-da-worktree> comando="<comando>"
<!-- conformidade-worktree-fim -->
```

- `obrigatoria` -- escrever arquivo ou trocar de branch só dentro de
  uma pasta cujo caminho bate com o glob.
- `antes-de-remover` -- ao remover uma worktree, se o arquivo existir
  dentro dela, roda o comando na pasta desse arquivo.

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

## Prática recomendada, fora do que o módulo checa sozinho

Nem toda regra de um projeto dá pra virar checagem automática -- regra
que depende de entendimento ou opinião continua exigindo conferência
humana (ver [O que este módulo nunca decide sozinho](#o-que-este-módulo-nunca-decide-sozinho)
abaixo). Uma prática que ajuda a não perder essa parte de vista:
manter, no próprio projeto (nunca dentro deste módulo -- ver
[Instalação](#instalação) acima, nenhum arquivo daqui cita nome de
projeto nenhum), um documento-checklist cruzando cada regra do arquivo
de instruções do projeto (o arquivo apontado por
`.claude/instrucoes-caminho`) contra o mecanismo real que a aplica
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
