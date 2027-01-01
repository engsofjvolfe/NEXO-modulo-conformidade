# 0081 — Comando do git e do gh lido como eles mesmos leem

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0081 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* as travas que olham o texto de um comando do git ou do gh,
antes de ele rodar, passam a ler esse texto pela gramática do próprio
programa: opção longa abreviada, apelido do git, opção global e opção que
leva valor, configuração em linha e por arquivo incluído, branch nomeada e
o sinônimo `gh pr new`. É o aviso mais cedo, antes de a ação rodar; a
garantia, pra qualquer forma da ação, é a conferência pelo efeito
([decisions/0090](<0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)).

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-31-abertura-de-pr-pelo-sinonimo-gh-pr-new-passava>),
[findings.md](<../docs/findings.md#2026-12-31-conferencias-do-git-puladas-por-abreviacao-config-env-ou-apelido>),
[findings.md](<../docs/findings.md#2026-12-31-reescrita-de-branch-protegida-passava-por-reset-ou-pelo-nome>)
e
[findings.md](<../docs/findings.md#2026-12-31-merge-com-mensagem-lia-a-mensagem-como-branch>):
cada trava reconhecia uma forma escrita do comando -- `gh pr create`,
`--no-verify` inteiro, `-c` com a chave, `reset --hard`, a branch atual,
a primeira palavra depois de `merge` --, e o git e o gh aceitam outras
que fazem o mesmo.

Alternativas reais:

- **Acrescentar as formas vistas, uma a uma** -- descartada: é a mesma
  leitura por texto que deixou passar cada uma delas.
- **Barrar todo apelido e toda abreviação** -- descartada: apelido é
  configuração da pessoa, e barrar `git st` porque é apelido de
  `git status` só cria bloqueio falso.
- **Ler cada pedaço git como o git lê** -- opções globais com valor,
  apelido trocado pelo que ele quer dizer (o definido em linha ou na
  configuração; o git nunca usa apelido com nome de comando dele),
  abreviação de opção longa, opção que leva valor em cada subcomando, e
  a branch que o comando nomeia -- escolhida pra trava antes da ação.
  Pra reescrita de branch, a garantia é o efeito (decisions/0090): o
  conjunto de comandos do git que movem uma referência é grande, e o
  efeito não depende dele.

## Decisão

- `lib/common.sh` ganha a leitura de um pedaço git (`git_pedaco_ler`:
  `-C`, `-c`, `--config-env` e as outras opções globais com valor) e a
  troca do apelido (`git_pedaco_expandir_apelido`, até cinco níveis;
  apelido de shell, `!comando`, é conferido como um comando inteiro).
- Conferências do git (`git_conferencia_desligada`, seção 0p): além do
  que [decisions/0075](<0075-regras-protegidas-e-conferencias-do-git.md>)
  já barrava, `--no-verify` em qualquer abreviação que o git aceita
  (`--no-verif`, `--no-veri`...), em qualquer subcomando;
  `--config-env` com chave que liga os vigias ou o módulo; a configuração
  que traz outro arquivo (`include.path`, `includeIf.<condição>.path`); e
  apelido que faz qualquer uma dessas coisas -- usado, definido em linha
  ou definido com `git config alias.<nome>`. São os jeitos que a
  documentação do git dá pra um comando não chamar um vigia: a opção do
  subcomando e a configuração `core.hooksPath`, de qualquer fonte (em
  linha, por variável de ambiente `GIT_CONFIG_*`, por arquivo incluído) --
  a gravada no repositório é caminho protegido, conferido pelo efeito
  (decisions/0090).
- Reescrita de branch protegida (seção 3b): `comando_reescritas` diz
  quais branches o comando reescreve ou apaga, a atual ou a nomeada --
  `rebase`; `commit --amend`; `reset --hard`, e `reset` de qualquer modo
  que leva a branch atual a outro commit; `push` forçado (`-f`,
  `--force`, `--force-with-lease`, `+<ref>`) ou que apaga (`:<ref>`,
  `--delete`), pela branch de destino; `push --mirror` e `--all`
  forçado; `branch -f`, `-d`/`-D`, `-m`/`-M`, `-c`/`-C`; `update-ref` de
  `refs/heads/<branch>`, de `HEAD` ou por `--stdin`; `checkout -B`,
  `switch -C` e `worktree add -B`; `pull --rebase`; `fetch` forçado pra
  uma branch local; `filter-branch`. Qualquer uma delas protegida pede a
  frase de [decisions/0037](<0037-excecao-para-sobrescrever-develop-ou-main.md>)
  antes da ação; a forma que esta lista não tem é vista depois, pelo
  efeito (decisions/0090).
- Mesclagem sem PR (seção 3b): as branches que o merge traz vêm de
  `git_alvos_de_merge`, sem as opções nem o valor delas (`-m`, `-F`,
  `-s`, `-X`, `--into-name`...); cada uma precisa de PR.
- Abertura de PR (seções 3b e 3c): `ABRE_PR_INICIO` reconhece
  `gh pr create` e `gh pr new` no começo de um pedaço.

## Consequências

- `git branch -f <outra>` rodado numa branch protegida deixa de ser
  barrado como reescrita dela -- quem muda é a outra.
- Programa que roda o git ou o gh por dentro (`env`, `command`,
  `timeout`, `xargs`, `bash -c "..."`) esconde o comando do texto: o
  primeiro programa do pedaço é outro, e a trava antes da ação não o vê. O
  que ele faz de verdade -- commit sem os vigias, branch protegida
  reescrita, mesclagem sem PR, PR aberto -- é visto depois, pelo efeito
  (decisions/0090).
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
