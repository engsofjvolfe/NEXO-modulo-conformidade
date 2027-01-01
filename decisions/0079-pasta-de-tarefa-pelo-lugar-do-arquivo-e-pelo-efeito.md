# 0079 — A pasta de tarefa vale pelo lugar do arquivo e pelo efeito do comando

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0079 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* arquivo do projeto só se escreve dentro da pasta de tarefa
da sessão. Isso passa a valer pelo lugar do arquivo, e não pela pasta
onde a conversa está. E vale também no terminal: escrita por
redirecionamento é barrada antes, e qualquer outra escrita fora da pasta
de tarefa é vista depois do comando e para o trabalho até a pessoa
responder.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-28-terminal-escrevia-fora-da-pasta-de-tarefa>)
e
[findings.md](<../docs/findings.md#2026-12-28-trava-da-pasta-de-tarefa-olhava-a-pasta-da-sessao>):
a trava de `worktree: obrigatoria` comparava só a pasta atual da sessão
com o glob, e só na ação de escrever ou editar. Dentro de uma pasta de
tarefa, a IA escrevia em qualquer lugar; pelo terminal, escrevia na
pasta principal (`git restore`, redirecionamento, `cp`, `sed -i`).

Alternativas reais:

- **Lista de comandos que escrevem** -- descartada: proibir pelo nome
  sempre deixa outro comando
  ([decisions/0074](<0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)).
- **Conferir depois, pelo efeito, o que mudou** -- escolhida, junto com
  a conferência antes do que o próprio texto do comando mostra
  (redirecionamento).
- **Conferir também o que já está em commit** (a ponta da branch) --
  descartada: mesclagem e atualização da pasta principal são trabalho
  normal e deixam a pasta limpa; o que importa é o que fica fora de
  commit.

## Decisão

- Pasta de trabalho do projeto: a principal ou qualquer worktree
  (`pastas_de_trabalho_do_projeto`, `pasta_de_trabalho_de`,
  `lib/common.sh`); "dentro do projeto" (`dentro_do_projeto`) passa a
  ser estar numa delas. Pasta de tarefa da sessão: a pasta de trabalho
  onde a sessão está, quando a pasta atual bate com o glob
  (`pasta_de_tarefa_da_sessao`); a pasta principal nunca é pasta de
  tarefa. `fora_da_pasta_de_tarefa`: arquivo do projeto que não fica
  dentro dela.
- Escrever ou editar: barra pelo lugar do arquivo. Arquivo fora do
  projeto (ex.: `/tmp`) não é desta trava. A IA resolve.
- Terminal, antes (seção 2t de `antes-da-acao.sh`): todo destino de
  redirecionamento de todo pedaço (`PEDACO_REDIR_ARQUIVOS`), fora da
  pasta de tarefa, barra; a IA resolve, pela ação de edição.
- Terminal, depois: antes de a ação rodar, um retrato do que está fora
  de commit em cada outra pasta de trabalho -- `git status` sem regravar
  o índice e o conteúdo de cada arquivo por `git hash-object`, sem
  gravar nada (`retrato_guardar`); `depois-da-acao.sh` refaz e compara
  pelo conteúdo (`retrato_mudancas`). Mudou: a ação já rodou, e só a
  pessoa decide se desfaz ou mantém -- marca de bloqueio sem resposta,
  com a lista dos arquivos.
- Só com `worktree: obrigatoria` declarado; nunca pra assistente do
  módulo. A liberação da pessoa pra trava antes da ação vale pra ação
  inteira.

## Consequências

- Escrita de outra pessoa ou processo nas outras pastas de trabalho,
  durante o comando, aparece como se fosse do comando.
- Arquivo ignorado pelo `.gitignore` e conteúdo de submódulo não entram
  no retrato; operação que deixa a pasta limpa (`merge --ff-only`, troca
  de branch) não é acusada; mudança só no índice ou no modo é.
- Tempo a mais por ação de terminal com o bloco declarado: cerca de
  150 ms (medido com a máquina ocupada); cresce com o número de pastas de
  trabalho e de arquivos fora de commit.
- Assistente do módulo e redirecionamento da peça 15 passam a contar
  como do projeto as worktrees fora da pasta principal.
- Na bateria do grupo, 2154 casos, 880 deles gerados e 410 iguais à versão anterior; 43 versões quebradas de propósito, todas pegas. Bateria final, rodada depois de juntar todos os itens, num projeto de teste descartável com uma ferramenta inventada: 251 casos (15 de reprodução, 59 de comportamento, 7 de controle, 156 gerados com o esperado calculado pela construção de cada caso e 14 iguais à versão anterior), todos certos; a versão anterior falha em 123, só nos casos dos itens. 39 de 39 versões do código quebradas de propósito foram pegas.
- Confirmação ao vivo num projeto hospedeiro pendente -- ver
  [tasks.md](../docs/tasks.md).

## Nota de acompanhamento, 31-12-2026

*Em resumo:* o que fica fora da pasta de tarefa passa a ser comparado com a última conferência, depois de cada ação e no fim de cada resposta, e não só com o instante antes de cada ação.

*Em detalhe técnico:* ver [decisions/0090](<0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).
