# 0089 — O conteúdo do commit é conferido pelo vigia do git, em todo commit

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0089 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* as regras que o projeto declara pro conteúdo dos arquivos de
um commit (texto proibido ou exigido num arquivo, esquema puro, arquivo que
exige outro junto, pendência resolvida que só aponta) passam a ser
conferidas pelo próprio git, no que vai mesmo pro commit -- em todo commit,
escrito de qualquer jeito, feito pela IA ou não.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-31-conteudo-do-commit-so-conferido-no-comando-que-a-ia-escreve>):
as superfícies de commit que olham arquivo só eram conferidas pela seção 3
de `antes-da-acao.sh`, quando o texto do comando trazia `git commit`, e só
no que já estava preparado antes dele; o vigia do git conferia só a
mensagem ([decisions/0076](<0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>)).

Alternativas reais:

- **Reconhecer mais formas no texto do comando** (`git -C`, `git add &&`,
  `-a`, caminho no commit) -- descartada: continua sendo lista, e o
  índice que vai pro commit só existe quando o git o monta.
- **Conferir no vigia `pre-commit`, que o git chama com o índice do
  próprio commit** -- escolhida: o mesmo caminho de
  [decisions/0077](<0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>)
  e [decisions/0080](<0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).

## Decisão

- `commit_conteudo_violacoes` (`lib/convencao.sh`): as violações do que
  está preparado pro commit, no índice que o git usa (`GIT_INDEX_FILE`) --
  `commit-diff` (inclusive `tipo=exige-companheiro`), `commit-diff-novo`,
  `esquema-embutido` (peça 5) e pendência resolvida (peça 9). Veredito
  puro.
- `scripts/hooks/pre-commit` recusa o commit na primeira violação, com o
  padrão, o arquivo e o `motivo=` declarado. Sem `AUTORIZO-TRAVA`: o vigia
  do git não tem sessão; fora da IA, exceção é decisão da pessoa
  ([decisions/0075](<0075-regras-protegidas-e-conferencias-do-git.md>)).
- `antes-da-acao.sh`, seção 3, usa a mesma função antes do `git commit`
  que a IA escreve, com as travas da sessão -- aviso mais cedo; a
  garantia é o vigia.

## Consequências

- Commit feito à mão também é recusado pelo conteúdo, como já era pela
  mensagem.
- Padrão de conteúdo sem `absoluto=sim` liberado pela pessoa do lado da IA
  continua barrado pelo vigia, como os padrões da mensagem.
- Commit que não passa pelo `pre-commit` não é conferido: cherry-pick e
  revert sem conflito, `am`, a mesclagem sem conflito (o conteúdo dela já
  passou pelos commits que ela traz) e o commit que pula os vigias -- este
  barrado do lado da IA (decisions/0075, [decisions/0081](<0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>)).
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
