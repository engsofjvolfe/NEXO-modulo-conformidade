# 0062 — Reescrita de histórico reconhecida só no pedaço git do comando

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0062 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* um comando de terminal pode juntar vários comandos. A
trava de reescrita de histórico olha só os pedaços que são de fato um
comando git e lê o subcomando de verdade. Uma opção `-f` de outro
programa no mesmo comando (`test -f`, `rm -f`) ou a palavra "rebase"
num texto de busca não contam como reescrita. A abertura de PR é
reconhecida do mesmo jeito: só quando um pedaço do comando começa com
`gh pr create`.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-trava-de-git-e-de-pr-liam-o-comando-inteiro-como-um-texto-so>):
a seção 3b de `dispatch_pretooluse.sh` procurava `rebase`,
`commit --amend`, `reset --hard`, `push --force` ou ` -f ` em qualquer
ponto do comando inteiro, bastando a palavra `git` ou `gh` aparecer em
algum lugar dele. Um comando que só lia o estado do repositório,
terminado em `(test -f CLAUDE.md && wc -l CLAUDE.md)`, foi barrado
numa branch protegida como reescrita de histórico. A mesma leitura
deixava passar `git push origin main --force`, com a opção depois do
destino. A seção 3c tratava qualquer texto contendo `gh pr create`
(inclusive `echo "gh pr create"`) como abertura de PR.

Alternativas reais:

- **Ajustar a expressão regular única** (exigir `git push` antes do
  `-f`, por exemplo) -- descartada: continua lendo o comando inteiro
  como um texto só, sem saber a qual programa cada opção pertence.
- **Interpretar o comando com um analisador completo de shell**
  (aspas, variáveis, subcomandos) -- descartada: nenhuma ferramenta
  desse tipo existe garantida em todo sistema; o recorte por pedaço
  resolve os casos vistos.
- **Dividir o comando em pedaços (`&&`, `||`, `;`, `|`, parênteses,
  crase) e olhar só os pedaços que começam com o programa certo,
  lendo o subcomando depois das opções globais** -- escolhida.

## Decisão

`lib/common.sh` ganha três funções:

- `comando_segmentos` -- um pedaço do comando por linha.
- `comando_tem_segmento <início> <comando>` -- algum pedaço começa com
  o início pedido (expressão regular, depois de atribuição de
  variável).
- `comando_reescreve_historico <comando>` -- algum pedaço git
  reescreve histórico. Conta: subcomando `rebase`; `commit` com
  `--amend`; `reset` com `--hard`; `push` com `-f` ou `--force`
  (inclusive `--force-with-lease`); `branch` com `-f` ou `--force`
  (move a ponta de uma branch). Opções globais antes do subcomando
  (`-C <pasta>`, `-c <chave=valor>`, `--opção`) são puladas.

A seção 3b usa `comando_reescreve_historico` (tanto pra branch
protegida quanto pra `reescrita-exige-investigacao:`); a seção 3c usa
`comando_tem_segmento` pra reconhecer `gh pr create`.

## Consequências

- Teste isolado da função, 22 casos, todos certos -- entre eles o
  comando barrado de verdade (passa), `git log --grep=rebase` (passa),
  `git checkout -f` (passa), `git push origin main --force` (barra),
  `git push -uf`, `git -C <pasta> push -f`,
  `GIT_EDITOR=true git rebase --continue` (barram).
- Teste pelo despachante inteiro (JSON fabricado, projeto de teste com
  branch protegida declarada), 10 casos, todos certos -- incluindo
  `echo "gh pr create"` (passa) e `gh pr create` sem corpo (continua
  barrando).
- `git checkout -f`, `git worktree remove -f` e `git clean -f` deixam
  de contar como reescrita de histórico -- descartam mudança na pasta
  de trabalho, não reescrevem histórico.
- Fora desta decisão: refspec com `+` (`git push origin +main`) não é
  reconhecido como envio forçado; texto entre aspas contendo `&&` ou
  `;` pode quebrar um pedaço em dois; as outras checagens da seção 3b
  (merge, commit direto, troca de branch, `worktree add`) continuam
  procurando o texto em qualquer ponto do comando.
- Confirmação ao vivo, numa sessão nova, pendente -- ver
  [tasks.md](../docs/tasks.md).
