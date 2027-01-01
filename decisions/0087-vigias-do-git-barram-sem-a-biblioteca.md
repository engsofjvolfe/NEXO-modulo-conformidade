# 0087 — Vigias do git barram sem a biblioteca do módulo

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0087 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* se os vigias do git não acharem a biblioteca do módulo, eles
passam a barrar o commit, o envio ou o rebase, dizendo onde procuraram,
em vez de deixar passar sem conferir nada.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-31-vigias-do-git-deixavam-passar-sem-a-biblioteca>):
`commit-msg` saía com sucesso sem a biblioteca, e `pre-commit`,
`pre-push` e `pre-rebase` pulavam a conferência de branch protegida --
o mesmo "deixa passar, sem aviso" que
[decisions/0069](<0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>)
registrou como problema.

Alternativas reais:

- **Deixar passar, com aviso** -- descartada: aviso de vigia do git some
  no meio da saída do commit, e nada fica conferido.
- **Barrar** -- escolhida: é a falha fechada que o resto do módulo já
  usa (configuração faltando, `jq` ausente).

## Decisão

- `scripts/hooks/commit-msg`, `pre-commit`, `pre-push` e `pre-rebase`:
  sem `ganchos/lib/common.sh` ou `convencao.sh` na pasta do módulo,
  código 1, com a pasta procurada. Exceção é decisão da pessoa, fora da
  IA.
- Comentários de `pre-rebase` e `pre-push` corrigidos: `git rebase`
  também tem `--no-verify`, barrado do lado da IA
  ([decisions/0075](<0075-regras-protegidas-e-conferencias-do-git.md>)).

## Consequências

- Pasta do módulo incompleta (só `scripts/hooks/`, por exemplo) barra
  todo commit do projeto até ser consertada.
- Pasta do módulo inteira ausente (um disco não montado, por exemplo)
  continua fora do alcance: o git não acha o vigia e não roda nada.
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
