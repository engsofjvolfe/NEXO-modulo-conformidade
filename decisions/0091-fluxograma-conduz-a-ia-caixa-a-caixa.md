# 0091 — O fluxograma do projeto conduz a IA caixa a caixa

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0091 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o projeto declara, no arquivo de regras, o fluxograma dele:
caixas em fila ou em ramos, cada uma com o que a IA pode fazer nela e o
que precisa valer pra ela contar como cumprida. A IA faz o que as caixas
já alcançadas declaram, e o resto é barrado antes de acontecer,
pra pessoa liberar. Caixa que a IA acha que não se aplica espera a pessoa,
que decide. Mudar o que é de uma caixa já passada reabre ela e as
seguintes. Cada resultado de portão aparece na resposta da IA, onde a
pessoa lê. O projeto liga o script da peça à ferramenta de IA.

## Status

Aceito.

## Contexto

O projeto precisa que a IA siga o fluxograma dele do começo ao fim, caixa
por caixa, com a pessoa decidindo o que não se aplica e vendo o resultado
de cada etapa. Pesquisa:
[analysis.md](<../docs/analysis.md#2027-01-01-pesquisa-para-a-peca-do-fluxograma>).

## Decisão

- Peça 17, pasta `fluxograma/` do módulo, com o script
  `fluxograma.sh <momento>`, que o projeto liga à ferramenta de IA em cada
  momento, com a variável `FLUXOGRAMA_REGRAS` (o arquivo de regras onde
  mora o bloco da peça) e a entrada da ferramenta na entrada padrão.
  Momentos: `antes-da-acao`, `depois-da-acao`, `mensagem-da-pessoa`,
  `fim-da-resposta`, `conversa-resumida`, `linha-de-status`; consultas:
  `estado` e `vocabulario`. Barrar é código de saída 2, com o motivo na
  saída de erro; aviso pra IA sai na saída padrão.
- Bloco `<!-- conformidade-fluxograma-inicio -->` /
  `<!-- conformidade-fluxograma-fim -->`:
  - `estado:` -- pasta onde a peça guarda o progresso e o que cada sessão
    leu, relativa à pasta principal do repositório do arquivo de regras;
  - `campo: <dado> <expressão jq>` -- onde cada dado está na entrada da
    ferramenta: `sessao`, `acao`, `assistente`, `pasta-atual`, `arquivo`,
    `leitura-inicio`, `leitura-limite`, `busca-pasta`, `comando`,
    `codigo-de-saida`, `mensagem-da-pessoa`, `ultima-resposta`;
  - `acao: <tipo> <nome na ferramenta>...` -- tipos `ler`, `buscar`,
    `listar`, `escrever`, `editar`, `terminal`;
  - `saida: <momento> <expressão jq com $texto>` -- formato do aviso de
    cada momento; sem ela, texto puro;
  - `caixa: <id> [faz=<ação>[:<alvo>][,...]] [cumprida=<verificação>[:<alvo>][,...]] [pergunta="<texto>"] [depois=<caixa>[,...]]`,
    uma linha por caixa, cada uma com `cumprida=`, `pergunta=` ou os dois;
    `depois=` diz de quais caixas, declaradas antes dela, ela depende --
    sem `depois=`, da caixa anterior; com `depois=` vazio, de nenhuma.

  Ligada sem `FLUXOGRAMA_REGRAS`, sem o arquivo, sem `estado:` ou sem os
  campos `acao`, `mensagem-da-pessoa` e `ultima-resposta`, a peça barra
  toda ação, dizendo o que falta configurar. Sem nenhuma `caixa:`, toda
  ação passa.
- **Alvos** -- caminho relativo à raiz da pasta de trabalho, com `*` (um
  nível) e `**` (qualquer profundidade); comando, entre aspas, numa forma
  palavra por palavra, com `*` valendo uma palavra e `...` no fim valendo
  qualquer resto.
- **Vocabulário** -- cada ação e cada verificação é uma unidade da peça,
  um arquivo, descrita no próprio comentário (o que é, o alvo que pede);
  a lista sai desses comentários (`fluxograma.sh vocabulario`), e unidade
  nova entra como um arquivo a mais. A ação diz o que julga antes de
  rodar e, se for o caso, o que observa depois; o núcleo só compara o que
  ela observou com a última conferência. A peça nasce com: ações `ler` (ler,
  procurar, listar), `escrever` (escrever ou editar um arquivo, pela ação
  da ferramenta ou por redirecionamento no terminal), `rodar` (um
  comando), `commit` e `pr` (fazer um commit, abrir um PR -- pelo comando,
  reconhecido antes, ou de qualquer jeito, visto depois) e `acao` (uma
  ação da ferramenta pelo nome); verificações `lido`, `mudou`, `existe`,
  `rodou`, `limpo` e `pr-aberto`.
- **O que a IA pode fazer** -- o que as caixas já alcançadas (as atuais e
  as resolvidas) declaram em `faz=`; num comando composto, cada pedaço. Comando
  com substituição de comando, subshell, here-document, variável antes do
  programa, palavra reservada do shell no começo ou programa escrito com
  expansão conta como não reconhecido. Antes de a ação rodar:
  - declarada numa caixa já alcançada: passa;
  - declarada só numa caixa ainda não alcançada: barrada, com as caixas
    atuais e o que falta em cada uma; a IA faz o que falta, ou para e
    explica à pessoa por que uma caixa não se aplica; quando o que falta em
    cada caixa atual é só a confirmação da pessoa, nenhuma ação passa até a
    mensagem dela;
  - declarada em caixa nenhuma: fora do fluxo, e nenhuma ação passa até a
    mensagem da pessoa.

  As consultas da peça passam sempre: o script (pelo arquivo real) seguido
  de `estado` ou `vocabulario`, ou o interpretador que roda a peça antes
  dele. Escrever no arquivo de regras e na pasta de estado da peça é
  barrado sempre, e espera a pessoa.
- **Depois de cada ação e no fim de cada resposta** -- a peça compara o
  projeto com o da última conferência: mudança que nenhuma caixa já
  alcançada permite (um arquivo escrito por um programa que rodou, um
  commit, um PR) para o trabalho até a pessoa responder, contada uma vez.
- **`cumprida=`** -- verificações, todas valendo. `lido`: um arquivo do
  caminho lido por inteiro na sessão, depois do último resumo da conversa;
  `mudou`: um arquivo do caminho diferente do ponto de partida, em commit
  ou não; `existe`; `rodou`: o comando na forma, sozinho, com sucesso,
  enquanto a caixa é a atual; `limpo`: nada fora de commit; `pr-aberto`:
  PR aberto a partir da branch.
- **`pergunta=`** -- a caixa pede a confirmação da pessoa
  (`CONFIRMO-CAIXA:`), enquanto ela é atual; o texto é o que a IA
  pergunta.
- **Caixas atuais** -- cada caixa aberta cujas caixas de que depende estão
  resolvidas (cumpridas ou puladas). A passagem é conferida
  antes e depois de cada ação, a cada mensagem da pessoa e no fim de cada
  resposta, caixa por caixa a partir da atual, e fica registrada com a
  hora e a prova.
- **Reabertura** -- mudança no que é de caixas já alcançadas: se uma delas
  é atual, conta pra ela, e nada reabre; senão, a mais adiantada delas (a
  que nenhuma outra da lista depende) e todas as que dependem dela voltam a
  abertas: o que continua valendo passa de novo sozinho, e o resto --
  comando, confirmação, pulo -- é pedido de novo. Leitura nunca reabre.
- **Progresso** -- por branch da pasta de trabalho, na pasta de estado da
  peça; continua depois de um resumo da conversa e numa sessão nova. O
  ponto de partida é o commit em que o fluxograma viu a branch pela
  primeira vez; com a história da branch reescrita sem esse commit, ou com
  outras caixas ou outra ordem declaradas, o fluxograma recomeça.
- **Mensagem da pessoa** -- a que o campo `mensagem-da-pessoa` devolve; a
  expressão do campo pode escolher pela origem que a ferramenta informa
  (`select(.<origem> == "<da pessoa>") | .<texto>`). Sem mensagem, nada
  muda: nem a espera acaba, nem frase vale.
- **Frases da pessoa**: `AUTORIZO-PULAR-CAIXA: <caixa>` pula uma caixa
  atual; `CONFIRMO-CAIXA: <caixa>` confirma uma caixa atual;
  `AUTORIZO-FLUXO: <motivo>` libera a última ação que a peça barrou (o
  mesmo nome de ação, arquivo e comando), uma vez, e as caixas ficam como
  estão; o motivo precisa ter conteúdo de verdade. Frase pra uma caixa que
  não é atual vira aviso pra IA contar à pessoa.
- **O que a pessoa vê** -- toda resposta em que uma caixa mudou de estado
  (cumprida, pulada, reaberta) ou uma ação foi barrada traz, literais, as
  linhas que a peça dá -- uma por caixa, com o estado do fim da resposta, e
  uma por ação fora do fluxo --; sem elas, a resposta é barrada no fim, e a
  IA as escreve; a linha que já apareceu numa resposta barrada desta vez
  conta como mostrada. `fluxograma.sh estado` mostra, só lendo, o fluxograma
  inteiro, caixa por caixa, com o estado, a hora, a prova e o histórico;
  `fluxograma.sh linha-de-status` dá as caixas atuais.
- **O que a IA recebe** -- aviso das caixas atuais, do que falta em cada
  uma e do que elas podem fazer: a cada mensagem da pessoa, depois do resumo da conversa e
  depois de cada ação que mudou a posição.

## Consequências

- Cada verificação confere um fato: um arquivo que mudou quase nada conta
  como mudado.
- Condição que passa cedo -- só "o código mudou", na caixa do código --
  deixa a caixa cumprida no primeiro arquivo, e cada mudança seguinte
  reabre as caixas depois dela. `COMO-USAR.md` recomenda uma condição que
  marque o fim do trabalho da caixa (os testes passando, por exemplo).
- O que um comando declarado escreve fora do que as caixas alcançadas
  permitem para o trabalho logo depois dele, até a pessoa responder: é o
  que a caixa deixa o comando escrever (`escrever:`) que diz o que ele
  pode mudar.
- Um programa que a caixa deixa rodar age com os poderes de quem roda a
  ferramenta de IA, inclusive sobre a pasta de estado da peça; o que
  separa os dois é rodar a ferramenta isolada (contêiner ou usuário do
  sistema à parte), configuração da máquina.
- Testado num projeto descartável, com uma ferramenta de IA inventada:
  80 sequências sorteadas de 30 passos (32 com ramos) -- fluxogramas,
  ações, frases da pessoa, mudanças de fora e reescritas da história
  sorteadas, o esperado calculado por um modelo das regras escrito à parte
  do código --, todas iguais ao modelo; 119 casos dirigidos, cada um com o
  esperado escrito pela regra, todos certos; 49 versões do código
  quebradas de propósito, todas pegas.
- Confirmado ao vivo numa sessão real de uma ferramenta de IA, num projeto
  descartável, numa tarefa de três caixas (desenho, código com teste,
  revisão pela pessoa): a ação fora do fluxo barrada antes de rodar e a
  espera pela pessoa; cada caixa passando pelo fato, na ordem; a
  confirmação da pessoa; e as linhas de cada portão na resposta da IA.

## Nota de acompanhamento, 01-01-2027

*Em resumo:* o fluxograma segue a tarefa da sessão até a última caixa, mesmo fora da pasta dela; lê o comando como o shell lê; conta a última vez que um comando de conferência rodou, também depois de a caixa passar; não toma por trabalho o que chega do remoto; aceita cada frase no começo de uma linha, todas as da mensagem; a ação `pr` aceita a base permitida como alvo; e a caixa que declara alvo pra uma unidade que não leva alvo é recusada.

*Em detalhe técnico:* ver [decisions/0092](<0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).
