# 0074 — Bloqueio sem resposta e comandos permitidos no terminal

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0074 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* trava que só a pessoa resolve para o trabalho de verdade:
nenhuma ação passa até a próxima mensagem dela. Trava que a própria IA
resolve, fazendo o que a mensagem pede, diz isso e não para nada. E o
projeto pode declarar a lista do que roda no terminal; o resto é
recusado.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-27-conte-e-pare-sem-trava-depois>)
e
[findings.md](<../docs/findings.md#2026-12-27-proibir-pelo-nome-do-comando-deixa-outro-comando>):
toda trava mandava a IA "contar e parar", mas nada a impedia de seguir
com outra ferramenta; e uma trava escrita como "comando proibido"
sempre deixa outro comando que faz o mesmo. Ao mesmo tempo, boa parte
das travas não precisa da pessoa: pede só que a IA leia o arquivo
inteiro, leia o documento de que este depende, rode a revisão.

Alternativas reais:

- **Toda trava para o trabalho até a pessoa responder** -- descartada:
  trava que só pede leitura pararia a sessão sem motivo.
- **Marca só pra trava que a pessoa resolve; a IA resolve as outras**
  -- escolhida.
- Pro terminal: **mais nomes de comando proibidos** -- descartada:
  sempre sobra outro; **lista do que roda, declarada pelo projeto** --
  escolhida.

## Decisão

- Quatro formas de bloqueio (`lib/common.sh`): `block` (liberável;
  só a pessoa resolve), `block_resolvivel` (liberável; a IA resolve),
  `block_absoluto` (nunca liberável; só a pessoa resolve),
  `block_absoluto_resolvivel` (nunca liberável; a IA resolve).
- Trava que só a pessoa resolve, antes de uma ação, deixa a marca de
  bloqueio sem resposta na pasta de estado da sessão. Enquanto ela
  existir, nenhuma ação passa (`antes-da-acao.sh`, seção 00, antes de
  todas as outras) -- de nenhum tipo, nem da sessão principal nem de
  assistente do projeto. Assistente do módulo segue só a própria lista:
  o juiz confere o fim da resposta. A próxima mensagem da pessoa apaga a
  marca.
- Não deixam marca: trava de assistente do módulo; trava do fim da
  resposta (a correção é reescrever a resposta); trava que a IA
  resolve. A mensagem desta diz pra resolver fazendo o que ela pede,
  nunca chegando ao mesmo resultado por outro caminho.
- A IA resolve: leitura obrigatória, leitura parcial, reler antes de
  editar, citação sem leitura, ordem de escrita, sincronia, último do
  escopo, pendência sem ponteiro, esquema embutido, ponteiro longo,
  pasta de trabalho de tarefa, investigar antes de reescrever, mesclar
  sem `--no-ff`, PR com base errada, revisão de PR, corpo do PR,
  documentação antes do teste, gabarito não lido ou sem seção,
  comando fora da lista de terminal. Só a pessoa resolve: portão,
  branch protegida, mesclar sem PR, gabarito inexistente, pasta de
  estado, configuração faltando, pergunta sem formato declarado.
- Padrão declarado pelo projeto: só a pessoa resolve, a menos que ele
  declare `resolve=ia`.
- Peça 15, comandos permitidos no terminal: o projeto declara
  `permitido: <forma>` (palavras; `<valor>` = uma palavra que não
  começa com `-`; `<resto>`, só no fim, = qualquer palavra até o fim).
  Declarado o bloco, cada programa que um comando roda precisa bater
  com uma forma -- todo pedaço separado por `;`, `&`, `|`, `&&`, `||`,
  quebra de linha, parênteses, crase ou substituição de comando,
  inclusive dentro de aspas duplas; separador dentro de aspas, ou
  escapado, não separa; corpo de here-document não é comando; atribuição
  de variável no começo não conta. Nenhum pedaço escreve arquivo por
  redirecionamento (`/dev/null` e descritor não contam): escrever
  arquivo é ação de edição, com as travas dela. Vale pra sessão
  principal e pra assistente do projeto; assistente do módulo segue a
  própria lista. Sem o bloco, nada muda.

## Consequências

- Programa que roda outro programa (`env`, `bash -c`, `xargs`,
  `timeout`) declarado com `<resto>` libera o que vier depois dele --
  escolha do projeto.
- Sem lista de terminal declarada e sem trava da pessoa, cada ação dá o
  mesmo resultado de antes.
- Testado num projeto de teste descartável, com uma ferramenta
  inventada, 506 casos, por comportamento:
  - pra cada tipo de trava (padrão liberável ou absoluto, da pessoa ou
    da IA; pasta de estado; reler antes de editar), as ações seguintes
    de cada tipo, da sessão principal e de assistente do projeto,
    comparadas a um projeto de controle: barradas depois de trava da
    pessoa, iguais ao controle depois de trava da IA e depois da
    mensagem da pessoa; o juiz nunca barrado;
  - trava do fim da resposta e trava do juiz não mudam nada;
  - a frase depois da marca libera a trava original, uma vez;
  - ação isolada, do zero, igual à versão anterior;
  - 300 comandos gerados a partir de pedaços de resposta conhecida
    (programa permitido ou não, separador, parênteses, substituição,
    aspas que só enganam, here-document, redirecionamento), contra a
    lista; 60 gerados sem lista, iguais à versão anterior.

  Nove versões do código quebradas de propósito (marca não conferida,
  marca não apagada, marca em toda trava, juiz não isento, substituição
  dentro de aspas ignorada, redirecionamento ignorado, corpo de
  here-document lido como comando, juiz na lista do terminal,
  `resolve=ia` ignorado) foram pegas.
- Confirmação ao vivo numa sessão real pendente -- ver
  [tasks.md](../docs/tasks.md).

## Nota de acompanhamento, 28-12-2026

*Em resumo:* também deixa a marca de bloqueio sem resposta a trava depois de uma ação de terminal que mudou arquivo do projeto fora da pasta de tarefa.

*Em detalhe técnico:* ver [decisions/0079](<0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>).
