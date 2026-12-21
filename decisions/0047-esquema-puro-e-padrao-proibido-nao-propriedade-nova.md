# ADR 0047 — Esquema puro é padrão proibido, não propriedade nova

*Em resumo:* pureza de esquema embutido (achado adicional desta
rodada) não vira propriedade nova do artefato (`puro=sim`) -- é só mais
uma declaração de peça 5 (`tipo=proibido`,
`superficie=edicao,commit-diff,esquema-embutido`,
`valor=<regex-dos-campos-impuros>`, `caminho=<glob-de-onde-o-esquema-mora>`).
Registrada como decisão própria pra não ficar implícita.

## Status

Aceito.

## Contexto

Ao mapear a checagem de esquema impuro (hoje `schema_block_impure`,
com `description|example` fixo) contra as sete peças, a tentação
natural era criar um campo próprio no artefato (`puro=sim`) pra marcar
"este artefato é esquema de dado, e esquema de dado é dado puro".
Confrontado contra a peça 5 já desenhada pra "um padrão aparece ou não
num recorte de texto" (decisions/0044): as duas resolvem exatamente a
mesma pergunta.

Alternativas reais consideradas:

- **`puro=sim` como campo novo do artefato (peça 2), com a checagem de
  pureza embutida direto na resolução de artefato** -- descartada:
  duplicaria a mesma função (checar se um padrão proibido aparece num
  recorte) com outro nome; dois mecanismos resolvendo a mesma pergunta
  é o oposto de DRY de conceito, não só de código.
- **Pureza de esquema como declaração de peça 5** (`tipo=proibido`,
  `superficie=esquema-embutido` entre outras, `valor=` com os campos
  proibidos, `caminho=` filtrando onde o esquema mora) -- escolhida:
  reaproveita `padrao_checar`/`schema_block_impure` (parametrizada por
  `valor=`) sem nenhuma propriedade nova.

## Decisão

Nenhuma função nova além das já descritas em decisions/0044 (peça 5) --
esta ADR só registra a decisão de não criar `puro=sim`, fechando a
dúvida de desenho sem deixá-la implícita.

## Consequências

- Nenhuma mudança de código além da já coberta por decisions/0044.
- Projeto hospedeiro que queira pureza de esquema declara um `padrao:`
  próprio -- não existe atalho dedicado pra esse caso específico.
