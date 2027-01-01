# 0090 — O que muda de verdade é conferido pelo efeito, desde a última conferência

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0090 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* depois de cada ação da IA que pode escrever e no fim de cada
resposta, o módulo compara o estado de agora com o da última conferência:
os caminhos protegidos, a ponta de cada branch protegida (aqui e na cópia
do remoto), os commits novos, o que a branch de integração recebeu, o que
fica fora da pasta de tarefa e o PR aberto da branch. O que mudou sem poder
-- por qualquer comando, programa ou ferramenta, numa ação que falhou, num
comando que seguiu em segundo plano -- para o trabalho até a pessoa
responder.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-31-caminho-protegido-escapava-no-segundo-redirecionamento-e-partido-por-aspas>),
[findings.md](<../docs/findings.md#2026-12-31-reescrita-de-branch-protegida-passava-por-reset-ou-pelo-nome>),
[findings.md](<../docs/findings.md#2026-12-31-conferencias-do-git-puladas-por-abreviacao-config-env-ou-apelido>),
[findings.md](<../docs/findings.md#2026-12-31-merge-com-mensagem-lia-a-mensagem-como-branch>)
e
[findings.md](<../docs/findings.md#2026-12-31-abertura-de-pr-pelo-sinonimo-gh-pr-new-passava>):
as travas de caminho protegido no terminal, de reescrita de branch
protegida, de pular os vigias do git, de mesclar sem PR e de abrir PR liam
o texto do comando, e uma forma que esconde o que o comando faz (outro
programa que o roda, texto montado por um código, nome numa variável,
pasta trocada antes) passava. A conferência pelo efeito que já existia
([decisions/0079](<0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>))
comparava o antes e o depois de uma ação só, e deixava de fora a ação que
falha sem o momento "depois" e o comando que segue rodando em segundo plano.

Alternativas reais:

- **Mais formas reconhecidas no texto** -- descartada: proibir pelo texto
  sempre deixa outra forma
  ([decisions/0074](<0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)).
- **Retrato antes e depois de cada ação** -- descartada: o que acontece
  fora da janela da ação não é visto.
- **Vigia do git que vê toda mudança de referência**
  (`reference-transaction`) -- descartada: só cobre as referências, roda
  em toda operação do git de qualquer um, e não cobre caminho protegido
  nem PR.
- **Comparar com a última conferência, depois de cada ação e no fim de
  cada resposta** -- escolhida: toda mudança entre duas conferências é
  vista, venha de onde vier.

## Decisão

- Três retratos por sessão (`lib/convencao.sh`), guardados antes da
  primeira ação que pode escrever (`efeito_preparar`) e renovados a cada
  conferência (`efeito_conferir`):
  - caminhos protegidos: o conteúdo de cada arquivo de
    `caminhos_protegidos` -- numa pasta, todos, menos o repositório git que
    ela tenha dentro (a história de uma pasta protegida não é regra; a
    configuração e os vigias do git do projeto são caminhos protegidos
    próprios); objeto do git só pela existência;
  - referências do git: cada branch, cada cópia de remoto e o commit da
    pasta atual;
  - com `worktree: obrigatoria` (peça 10), o que está fora de commit nas
    pastas de trabalho que não são a pasta de tarefa da sessão.
- Conta, desde a última conferência:
  - caminho protegido com outro conteúdo, criado ou apagado;
  - branch protegida, na pasta ou na cópia de um remoto, apagada ou com a
    ponta num commit que não descende do de antes;
  - commit novo que não passou pelos vigias do git: o vigia `commit-msg`,
    ao aprovar, anota as chaves do commit na pasta de estado -- a árvore
    com a mensagem, e a mudança (`git patch-id`, que não muda quando o
    mesmo commit é reaplicado por rebase ou cherry-pick) com a mensagem
    (`commit_chaves_do_indice`); commit sem chave anotada
    (`commit_conferido`) não passou. Commit que chegou de um remoto (cópia
    atualizada por busca, pelo registro de referências do git) não é desta
    conta;
  - a branch de integração (peça 8) recebendo commit que não é mesclagem,
    ou mesclagem de um commit sem PR no remoto (`gh pr list --search`) --
    consultado só quando a branch de integração anda;
  - arquivo do projeto mudado fora da pasta de tarefa da sessão
    (decisions/0079), comparado só fora das pastas de tarefa da conferência
    anterior e da atual;
  - no fim da resposta, PR aberto pela branch da pasta atual, de qualquer
    jeito que tenha sido aberto, que ainda não foi conferido na sessão e
    não cumpre a base, a revisão de PR ou o gabarito de PR
    (`pr_abertos_pendencias`; sem remoto, ou sem resposta do `gh`, nada --
    sem acesso ao remoto, não há como abrir PR).
- O que a pessoa liberou pra uma ação (`AUTORIZO-TRAVA` da trava de regra
  protegida, da conferência do git desligada ou da pasta de tarefa; a frase
  de sobrescrever branch protegida,
  [decisions/0037](<0037-excecao-para-sobrescrever-develop-ou-main.md>)) é
  aceito na conferência dessa ação.
- O que conta barra sem exceção (`block_absoluto`, com a marca de bloqueio
  sem resposta), numa mensagem só (`efeito_bloquear`): já aconteceu, e só a
  pessoa decide se desfaz ou mantém. Cada mudança é contada uma vez.
- As travas pelo texto do comando continuam antes da ação, como aviso mais
  cedo; a garantia é o efeito.

## Consequências

- Mudança feita por outra pessoa, ou por um processo, entre duas
  conferências aparece como do trabalho da IA -- inclusive uma reescrita
  do remoto trazida por `git fetch` e a edição que a própria pessoa fizer
  num caminho protegido --, contada uma vez.
- Sem os vigias do git ligados, nenhum commit tem chave anotada, e todo
  commit novo conta como sem as conferências.
- Commit que o git grava sem `commit-msg` conta como sem as conferências:
  revert e `am` sem conflito, e o passo de rebase com conflito resolvido,
  quando a mudança dele fica outra e o git não chama o `commit-msg`.
- Avanço de branch protegida que descende da ponta de antes (mesclagem,
  envio normal) não é reescrita; commit direto continua com o vigia
  `pre-commit` ([decisions/0077](<0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>)).
- Custo medido: cerca de 0,3 s a cada conferência, com a pasta do módulo
  (134 arquivos) e o resto protegido num disco de rede; cresce com o número
  de arquivos protegidos. A consulta ao `gh` acontece só quando a branch de
  integração anda e no fim de cada resposta, numa branch de tarefa com
  remoto.
- Testado num projeto de teste descartável, com uma ferramenta inventada:
  942 casos, com o esperado calculado pela construção de cada caso
  (comandos, caminhos, nomes de arquivo, respostas do juiz e ações que
  mudam regra, branch ou commit por formas que o texto não mostra -- numa
  ação que falha, em segundo plano --, gerados por combinação) e casos de
  controle, todos certos; a versão anterior falha em 463 -- 462 nos casos
  dos itens e um de controle, um bloqueio falso dela (`git branch -f
  <outra>` rodado na branch protegida). 600 ações comuns sorteadas, em duas
  sequências, com os vigias do git ligados (348 passaram, 252 barradas),
  deram o mesmo resultado da versão anterior. 50 versões do código
  quebradas de propósito, todas pegas.
- Confirmação ao vivo numa sessão real pendente -- ver
  [tasks.md](../docs/tasks.md).
