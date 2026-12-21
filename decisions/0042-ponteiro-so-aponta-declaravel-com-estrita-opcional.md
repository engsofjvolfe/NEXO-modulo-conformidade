# ADR 0042 — Ponteiro-só-aponta declarável, com estrita opcional

*Em resumo:* `so-ponteiro=sim` (peça 2, campo do artefato) generaliza o
item 17 de `pre_edit_safety.sh` ("handoff.md só aponta, nunca
descreve") pra qualquer artefato que um projeto hospedeiro queira
marcar com a mesma regra -- shape check mecânica (bullet sem link
markdown, mais de 200 caracteres) sem mudança de lógica, generalizada
pra receber o texto como argumento (`linha_ponteiro_violada`,
`lib/common.sh`) em vez de hardcoded a um caminho. `so-ponteiro-estrita=bloqueio`
é opcional; sem ele, o comportamento default é o mesmo judgment-gate de
hoje (cruza com um `portao:` de mesmo id, peça 7).

## Status

Aceito.

## Contexto

A checagem "linha de lista longa sem link markdown" já era mecânica,
mas hardcoded a `/docs/handoff.md` -- só esse um arquivo, em qualquer
projeto hospedeiro que instalasse este módulo, podia usar a regra.
Generalizar exigia decidir dois pontos: (a) a quem a checagem se
aplica -- não pode ser todo `.md`, ou qualquer lista longa em qualquer
documento dispararia; (b) manter, por padrão, o comportamento
judgment-gate real de hoje (pergunta, não bloqueio direto), sem
regressão.

Alternativas reais consideradas:

- **Shape check sempre ativa, em todo `.md`** -- descartada: bloquearia
  lista longa legítima em documento que nunca teve a intenção de "só
  apontar" (ex.: `concept.md`, que descreve de verdade).
- **Ativação por campo booleano simples (`so-ponteiro=sim`), sempre
  bloqueio direto** -- descartada: regressão de comportamento -- o item
  17 real hoje é pergunta (judgment-gate), não bloqueio sem exceção.
- **Ativação por `so-ponteiro=sim`, com `so-ponteiro-estrita=bloqueio`
  opcional** -- escolhida: default preserva o comportamento real de
  hoje (ausência de `so-ponteiro-estrita` = julgamento, cruzando com
  `portao:` de mesmo id); projeto que queira mais rigor declara a
  opção.

## Decisão

`lib/common.sh` ganha `linha_ponteiro_violada(texto)` -- mesma lógica
de hoje, texto como argumento posicional. `lib/convencao.sh` ganha
`artefato_so_ponteiro_modo(id)` -- `"bloqueio"` | `"julgamento"`
(default) | vazio (não é so-ponteiro). `pre_edit_safety.sh` item 17:
ativa a checagem só se `artefato_so_ponteiro_modo` do artefato que casa
com o arquivo editado não for vazio; modo `"bloqueio"` chama `block()`
direto; modo `"julgamento"` procura `portao_por_id` do mesmo id --
encontrado, vira pergunta/confirmação daquele portão (peça 7); não
encontrado, bloqueio direto citando a lacuna de configuração
("so-ponteiro=sim declarado sem portao: correspondente") -- falha
fechada, nunca liberação silenciosa.

## Consequências

- `bash -n` sem erro em `lib/common.sh`, `lib/convencao.sh`,
  `pre_edit_safety.sh`.
- Projeto hospedeiro sem nenhum artefato `so-ponteiro=sim` declarado: a
  checagem não ativa pra nenhum arquivo.
- Comportamento default (ausência de `so-ponteiro-estrita`) preserva,
  sem regressão, o judgment-gate já existente hoje pro item 17.
- Teste ao vivo, nos dois modos, numa sessão nova, ainda pendente --
  ver `tasks.md`.
