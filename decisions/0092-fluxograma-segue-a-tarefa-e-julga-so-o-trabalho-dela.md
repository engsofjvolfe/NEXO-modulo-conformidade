# 0092 — O fluxograma segue a tarefa até o fim e julga só o trabalho dela

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0092 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o fluxograma (peça 17) segue a tarefa da sessão até a última
caixa, mesmo depois de a pasta da tarefa ser removida; lê o comando como o
shell lê, com texto em várias linhas; conta a última vez que um comando de
conferência rodou, também depois de a caixa passar; não toma por trabalho
o que chega do remoto; aceita cada frase da pessoa escrita no começo de
uma linha, todas as da mensagem, na ordem; e deixa a caixa declarar a base
do PR. Unidade do vocabulário que não leva alvo diz isso no próprio
arquivo, e a caixa que declara alvo pra ela é recusada.

## Status

Aceito.

## Contexto

O fluxograma precisa acompanhar a tarefa inteira, inclusive as caixas do
fim, que acontecem fora da pasta da tarefa (limpeza, atualizar a branch de
integração). Precisa ler um comando com texto em várias linhas (a mensagem
de commit com título e tópicos) como um comando só. Uma conferência que
falha depois de ter passado precisa contar. O que outras pessoas fizeram e
chegou pelo remoto não é trabalho da tarefa. A pessoa pode escrever mais de
uma frase na mesma mensagem, e uma frase citada ou negada no meio do texto
não é a decisão dela. E o projeto precisa dizer pra qual base o PR pode ser
aberto. Achados de 01-01-2027 em
[findings.md](<../docs/findings.md#2027-01-01-comando-com-texto-em-varias-linhas-barrado>)
e nas entradas seguintes.

## Decisão

- **Andamento da tarefa** -- o progresso das caixas é guardado por branch
  (o andamento dela). A sessão segue o andamento em que está até ele
  terminar, mesmo numa pasta de outra branch ou depois de a pasta da tarefa
  ser removida; terminado (toda caixa cumprida ou pulada), ela passa, na
  mensagem seguinte da pessoa, a seguir o andamento da branch da pasta.
  Sessão nova começa no andamento da branch da pasta. As linhas que a
  resposta já mostrou contam por andamento. A história reescrita só é
  conferida quando a pasta está na branch do andamento.
  `fluxograma.sh estado` mostra também, uma linha cada, os andamentos de
  outras branches que uma sessão segue e ainda têm caixa aberta.
- **Lugar** -- os fatos (arquivos, commits, PRs) vêm da pasta de trabalho
  onde a sessão está e da branch dela. Quando o lugar muda, a última
  conferência do lugar de antes é comparada com ele mesmo, se a pasta dele
  ainda existe na mesma branch, e o lugar novo começa a comparação do
  zero.
- **Comando como o shell lê** -- texto entre aspas continua uma palavra só,
  com as quebras de linha dele; barra invertida no fim da linha junta as
  linhas; dentro de aspas duplas, a barra só escapa `$`, `` ` ``, `"`, `\`
  e a quebra de linha; comentário (de `#` no começo de uma palavra até o
  fim da linha) fica de fora. Cada coisa que a ação faz (elemento) passa inteira
  entre as partes da peça, com quebra de linha no valor, e os comandos
  rodados chegam às verificações como rodaram. Nomes de arquivo com acento
  chegam como são.
- **A última vez vale** -- `rodou` confere a última vez que um comando na
  forma rodou sozinho desde que a caixa ficou atual. O contrato da
  verificação ganha `FX_CONFERE_DEPOIS_<nome>=sim`: a verificação continua
  conferida depois de a caixa passar, com a mesma hora de início da caixa,
  e, quando deixa de valer, a caixa reabre, com as que dependem dela.
  `rodou` é dessas.
- **O que chega do remoto** -- um commit é de fora quando, na primeira vez
  que a peça o vê num lugar, ele já está numa referência do remoto e foi
  feito antes da última vez que a peça olhou esse lugar (a peça olha o
  lugar a cada momento em que é chamada; na primeira vez que olha um
  lugar, o que já está lá conta como feito antes). Commit de fora não é
  commit feito (ação `commit`), e o arquivo que ele mudou se compara com a
  versão desse commit, não com o ponto de partida (verificação `mudou`,
  conferência pelo efeito). Commit feito aqui e enviado na mesma ação é do
  trabalho. Um PR fechado ou mesclado continua sendo da branch: fechar ou
  mesclar não é abrir.
- **Conferência que não consegue olhar** -- a ação cujo retrato não
  consegue olhar agora (o gh sem resposta, por exemplo) sai com 1, e a
  conferência dela fica pra próxima vez.
- **Frases da pessoa** -- cada frase vale no começo de uma linha da
  mensagem (espaços antes não contam); todas as linhas com frase valem, na
  ordem da mensagem, cada uma contra as caixas como ficaram depois da
  anterior. Cada frase dá um aviso pra IA: o que ela fez, ou por que não
  valeu. Frase em outro lugar da linha não vale, e o aviso diz isso.
- **Unidade sem alvo** -- a unidade que não leva alvo declara
  `FX_ACAO_SEM_ALVO_<nome>=sim` ou `FX_VERIFICACAO_SEM_ALVO_<nome>=sim`;
  caixa que declara alvo pra ela (mesmo vazio) é erro de configuração, que
  barra toda ação citando a caixa e a unidade. `fluxograma.sh vocabulario`
  mostra "Não leva alvo." nessas unidades. Hoje: `commit`, `limpo` e
  `pr-aberto`.
- **Base do PR** -- `pr:<base>` (com `*` e `**`): antes, `gh pr create` ou
  `gh pr new` com a base dita por `--base` ou `-B` (`--base <b>`,
  `--base=<b>`, `-B <b>`, `-B<b>`; vale a última); comando sem base dita
  não bate. Depois, a base do PR aberto. `pr` sem alvo vale pra qualquer
  base.
- **Antes do primeiro registro** -- toda leitura do estado da peça que
  ainda não existe é silenciosa.

## Consequências

- Uma sessão que muda de tarefa no meio de um andamento continua nele até
  as caixas dele passarem ou a pessoa pular as que faltam.
- Commit de outra pessoa feito durante a ação da IA e trazido por ela na
  mesma ação conta como do trabalho.
- Um comando que muda de pasta na mesma ação em que um programa escreve na
  pasta nova deixa essa escrita fora da comparação: o lugar novo começa do
  zero.
- Um andamento começado pela versão anterior da peça continua sem barreira
  nem reabertura; na primeira resposta, as linhas de portão já mostradas são
  pedidas de novo, uma vez.
- Testado num projeto descartável, com uma ferramenta de IA e um gh
  inventados: 117 casos dirigidos, cada um com o esperado escrito pela
  regra, todos certos, e os 119 casos da peça também; 80 sequências
  sorteadas de 30 passos -- com remoto, outra pessoa enviando commits,
  `git pull`, `git push`, commits com tópicos, comentários e várias frases
  por mensagem --, todas iguais ao modelo das regras escrito à parte do
  código; 85 versões do código quebradas de propósito, todas pegas.
