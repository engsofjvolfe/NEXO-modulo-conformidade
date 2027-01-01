# 0084 — Resposta do juiz lida no fim, sem cerca de código

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0084 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* quando o projeto declara a resposta do juiz em JSON, a
resposta passa a ser aceita também com texto antes ou dentro de uma
cerca de código, como já era aceito "aprovado" na última linha. E o
motivo de um bloqueio em JSON passa a ser mostrado sozinho, sem o JSON
em volta.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-31-resposta-do-juiz-com-texto-ou-cerca-barrava>):
`julgamento_aprovado` comparava a resposta inteira com a forma
declarada; uma aprovação com uma frase antes, ou embrulhada em
` ```json `, barrava o commit. `julgamento_motivo` só sabia tirar
"bloqueado:" da forma de texto.

Alternativas reais:

- **Exigir só a forma, mais nada** -- descartada: a forma de texto já
  aceita algo antes, e a ferramenta que roda o juiz pode embrulhar a
  resposta sem o juiz pedir.
- **Procurar a forma em qualquer ponto da resposta** -- descartada: um
  JSON citado no meio de uma explicação viraria veredito.
- **O fim da resposta, sem as linhas de cerca de código, é um JSON só**
  -- escolhida, o mesmo critério da forma de texto (a última linha).

## Decisão

- `julgamento_sem_cerca`, `julgamento_json` (`lib/convencao.sh`, peça
  13): sem as linhas de cerca, o menor fim da resposta que é um valor
  JSON só, lido por inteiro.
- `julgamento_aprovado`: última linha "aprovado" (sem cerca), ou esse
  JSON igual à forma declarada de aprovado.
- `julgamento_motivo`: com a forma de bloqueado declarada e a resposta
  em JSON, o valor que fica no lugar de `$texto` na forma -- achado pela
  própria forma, sem nome de campo no módulo; senão, como antes.

## Consequências

- JSON seguido de texto continua sem aprovar.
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
- Confirmação ao vivo, num commit julgado pelo juiz de verdade,
  pendente -- ver [tasks.md](../docs/tasks.md).
