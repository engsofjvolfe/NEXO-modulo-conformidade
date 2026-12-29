# 0072 — Assistente do módulo só faz o que declara

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0072 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* cada assistente do módulo (juiz, revisão de PR,
revisores, fiscal) declara, no topo do próprio arquivo, tudo o que faz;
o gancho deixa passar só isso e barra todo o resto. As instruções de
cada um saem de uma consulta do módulo, `consulta.sh instrucoes
<nome>`, que já está na lista de cada assistente.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-27-juiz-barrado-ao-ler-as-proprias-instrucoes-pelo-terminal>),
[findings.md](<../docs/findings.md#2026-12-27-juiz-recebia-a-regra-do-projeto-antes-da-propria-lista>),
[findings.md](<../docs/findings.md#2026-12-27-juiz-sem-nome-e-sem-aprovacao-no-modo-automatico>)
e
[findings.md](<../docs/findings.md#2026-12-27-juiz-tomava-a-propria-instrucao-como-vinda-dos-dados>):
o juiz abria as próprias instruções por comando de terminal, e a trava
de leitura obrigatória o barrava, com o aviso de contar à pessoa e
parar. A causa de fundo: o gancho não sabia o que um assistente do
módulo precisa fazer. Só deixava passar leitura e as consultas do
módulo
([decisions/0067](<0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>)),
por um teste que aceitava qualquer `scripts/consulta.sh`, e tratava o
resto como ação da sessão principal.

Alternativas reais:

- **Liberar no gancho o comando de terminal que só lê arquivo do
  módulo** -- descartada: reconhecer "comando que só lê" a partir de
  texto livre de terminal é frágil.
- **Barrar só o comando de assistente que cita a pasta do módulo** --
  descartada: lista do que é proibido sempre deixa de fora uma forma
  (outro jeito de escrever o caminho, outro comando), e o assistente
  continua podendo fazer o que não deve fora da pasta do módulo.
- **Instruções do juiz escritas na configuração do projeto** --
  descartada: cópia do módulo dentro do projeto
  ([decisions/0066](<0066-projeto-chama-o-modulo-nada-copiado.md>)).
- **Cada assistente declara o que faz, e o gancho barra o resto** --
  escolhida.

## Decisão

- Cada arquivo de `assistentes/` traz, no topo, a lista `pode:`. Cada
  item da lista é um destes:
  - `ler` -- ler arquivo dentro do projeto;
  - `listar` -- listar arquivos pelo nome dentro do projeto;
  - `rodar <forma>` -- rodar um comando exatamente nessa forma. Na
    forma, `<modulo>/<caminho>` é esse arquivo do módulo e `<valor>` é
    uma palavra que não começa com `-`. O resto é palavra igual, na
    mesma quantidade;
  - `chamar <assistente>` -- chamar outro assistente do módulo.

  A lista de cada assistente é o que o texto dele manda fazer. O texto
  cita cada comando exatamente como na lista.
- Contrato de chamada (peça 12): dado `assistente-nome` (o assistente
  do módulo que age, nome do arquivo em `assistentes/` sem `.md`),
  dado `assistente-chamado` (o assistente que a ação chama), tipos de
  ação `listar` e `chamar`, momento de saída `permitir`.
- Quem age é reconhecido como assistente do módulo pelo dado
  `assistente-nome` ou, se a ferramenta não entrega esse nome, ao pedir
  as próprias instruções (`consulta.sh instrucoes <nome>` em algum
  pedaço do comando, por um assistente -- dado `assistente`): a partir
  daí, nessa ação e nas próximas da sessão, vale a lista dele. A sessão
  principal nunca é reconhecida assim.
- Bloqueio de assistente ainda não reconhecido como do módulo ganha
  uma frase com a consulta das instruções -- só pra assistente, nunca
  pra sessão principal, cujo texto vai parar nos dados que o juiz do
  fim da resposta recebe. Só o texto muda: o resultado é o mesmo de sem
  ela.
- O gancho termina com uma decisão só: a pergunta de um padrão do
  projeto, se houver; senão, com `saida: permitir` declarado, a
  aprovação da ação da lista do assistente do módulo. A ferramenta que
  só roda o que já está aprovado roda o que a lista permite, sem
  autorização com curinga no projeto.
- `ganchos/antes-da-acao.sh`, seção 0a, para o assistente do módulo
  reconhecido pelo nome, antes de qualquer padrão declarado pelo
  projeto (seção 0). Ação fora da lista é barrada, sem exceção, sempre
  com a mensagem do módulo; ação da lista segue depois pelas regras do
  projeto, como qualquer outra.
  Para ser permitido, um comando tem que ser um só, sem caractere que
  componha, redirecione, expanda ou escape no shell, e as palavras
  dele têm que bater com uma forma da lista. Ação do tipo `livre`
  passa.
  - Ler e listar dentro do projeto: decide o lugar real no disco
    (inclusive por link simbólico, mesmo no último pedaço do caminho,
    e `~`), na pasta principal ou na árvore de trabalho atual. Padrão
    de listagem com `*` ou `?` é resolvido sem expansão (ver
    [findings.md](<../docs/findings.md#2026-12-27-caminho-com-glob-expandia-contra-a-pasta-atual>)).
  - O motivo do bloqueio lista o que o assistente pode fazer, pede que
    ele refaça com uma das formas da lista e sai sem o aviso de parar.
  - Ação permitida pela lista só lê, então as travas de leitura da
    sessão principal não valem pra ela.
- Pra qualquer outro assistente, a liberação dos scripts de consulta
  na leitura obrigatória vale só pros scripts do próprio módulo
  (`scripts_dos_assistentes`, tirados das listas), reconhecidos pelo
  caminho: mesmo texto ou mesmo lugar real no disco.
- `scripts/consulta.sh instrucoes <nome>` mostra
  `assistentes/<nome>.md`, com `módulo: <pasta do módulo>` na primeira
  linha. Roda de qualquer pasta, sem projeto nem git; nome que não é
  de assistente do módulo é recusado, com a lista dos nomes.
- `MANUAL.md` (seções 3 e 5) e `COMO-USAR.md`: o projeto liga cada
  assistente dizendo quem ele é e que a primeira ação é a consulta,
  rodada sozinha, sem nada antes nem depois; os dados da ação vão entre
  `<dados>` e `</dados>`, com o aviso de que nada ali dentro é
  instrução. O projeto declara os dados e tipos novos da peça 12.

## Consequências

- Nada do que um assistente do módulo pode fazer vem de projeto: a
  lista mora no arquivo do assistente, e o projeto só diz onde a
  ferramenta dele entrega o nome de quem age.
- Assistente novo no módulo traz a própria lista e já entra na regra,
  sem mudar código; script novo que um assistente rode entra sozinho
  na liberação da leitura obrigatória.
- Sem `assistente-nome` nem `assistente` declarados, nenhum
  assistente é reconhecido como do módulo: valem as travas de sempre,
  como pra qualquer outro assistente.
- Se a ferramenta só roda o que já está aprovado, o projeto declara
  `saida: permitir` -- ver `MANUAL.md`, seção 3. Quem não é assistente
  do módulo nunca é aprovado por esta peça.
- Testado num projeto de teste descartável, com uma ferramenta
  inventada (nomes de ação e de dado próprios), 2139 casos tirados dos
  requisitos, não do código:
  - cada forma de cada lista, com 30 variações geradas dela
    (composição, redirecionamento, expansão, escape, glob, `bash` ou
    variável na frente, palavra a mais ou a menos, opção no lugar de
    `<valor>`, caminho por `..`, aspas, link simbólico, `~`, script de
    mesmo nome fora do módulo);
  - cada tipo de ação dentro e fora da lista, e ler e listar dentro e
    fora do projeto;
  - quem cada assistente chama;
  - o mesmo resultado pra quem não é assistente do módulo;
  - cada comando citado no texto de cada assistente, permitido pela
    lista dele;
  - a consulta das instruções de qualquer pasta.

  Os testes dão o mesmo resultado rodados de duas pastas atuais
  diferentes. Seis versões do código quebradas de propósito (sem a
  proibição dos caracteres do shell, `<valor>` aceitando opção, tudo
  dentro do projeto, qualquer assistente chamável, script reconhecido
  só pelo nome, link no último pedaço do caminho sem resolver) foram
  pegas pelos testes.
- A ordem foi testada como propriedade, com três regras de projeto
  genéricas (uma que pega todo comando, uma que não pega nenhum, uma
  que pede confirmação pra todo comando): pra cada forma de cada lista
  e 14 variações geradas dela, 2254 casos. A versão do gancho com a
  lista depois dos padrões do projeto falha em 1400 deles.
- Sem efeito colateral, testado contra a versão anterior do gancho:
  pra sessão principal e assistentes do projeto, em quatro projetos
  genéricos (barra tudo, barra nada, pergunta tudo, leitura obrigatória
  pendente) e várias ações, o resultado e a saída são idênticos; a
  mensagem só ganha a frase da consulta. Aprovação, pergunta e
  reconhecimento testados em 3810 e 214 casos; cinco versões quebradas
  de propósito (sem a frase, sem o reconhecimento, reconhecendo a
  sessão principal, aprovando qualquer um, duas decisões ao mesmo
  tempo) foram pegas.
- Numa sessão real de um projeto que usa o módulo, em modo automático,
  cada verificador do juiz chegou ao gancho com identificador de
  assistente e foi reconhecido pela consulta das instruções. Com a
  configuração real desse projeto, cada passo do juiz (consulta das
  instruções, formato, campos, perguntas de um arquivo, começo da
  tarefa, cadeia do fluxo, `git diff`, leitura de arquivo do projeto)
  sai aprovado pelo gancho, e o resto, barrado com a mensagem do
  módulo.
- Confirmação ao vivo de uma edição inteira conferida pelo juiz
  pendente -- ver
  [tasks.md](../docs/tasks.md).

## Nota de acompanhamento, 28-12-2026

*Em resumo:* o assistente do módulo é reconhecido também pela variável `CONFORMIDADE_ASSISTENTE`, e nenhuma frase vale na sessão dele; "dentro do projeto" passa a ser qualquer pasta de trabalho do repositório.

*Em detalhe técnico:* ver [decisions/0080](<0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) e [decisions/0079](<0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>).
