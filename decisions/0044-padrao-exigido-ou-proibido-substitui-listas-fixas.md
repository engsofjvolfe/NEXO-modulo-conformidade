# ADR 0044 — Padrão exigido ou proibido substitui listas fixas

*Em resumo:* `padrao:` (bloco
`<!-- conformidade-padroes-inicio/-fim -->`, peça 5) substitui um
conjunto de listas/regex fixas escritas direto no código deste módulo
(trailer de commit proibido, pureza de esquema, linha de Licença
obrigatória, narrativa de commit proibida) por uma única gramática
declarativa (`tipo=proibido` | `tipo=exigido-se`), lida pela mesma
função (`padrao_checar`) tanto no momento da edição quanto no momento
do commit -- nunca duas cópias de regex entre `pre_edit_safety.sh` e
`pre_commit_hygiene.sh`.

## Status

Aceito.

## Contexto

Quatro regras distintas (trailer `Co-Authored-By` proibido, campo
impuro em esquema embutido, linha de Licença exigida numa tabela de
cabeçalho, narrativa de commit proibida) resolviam a mesma pergunta de
forma -- "um padrão de texto aparece, ou não, num recorte específico"
-- cada uma com a própria regex escrita à mão, em mais de um lugar do
código (edição e commit), sem nenhuma garantia de que as duas cópias
continuassem iguais ao longo do tempo.

Alternativas reais consideradas:

- **Generalizar só a função que compara regex, mantendo cada regra
  como constante própria no código** -- descartada: continua exigindo
  editar o código deste módulo pra declarar uma regra nova ou mudar uma
  existente, quebra do agnosticismo.
- **Gramática declarativa única (`padrao:`), lida do arquivo de
  instruções do projeto hospedeiro, com `superficie=` nomeando onde o
  recorte de texto vem de cada hook chamador** -- escolhida: qualquer
  projeto declara quantas regras quiser, sem editar código; os dois
  momentos (edição, commit) continuam chamando a mesma função central.
- **`puro=sim` como propriedade nova do artefato, pra pureza de
  esquema** -- descartada, registrada à parte em decisions/0047
  (duplicaria a mesma pergunta que `padrao:` já resolve, só com outro
  nome).

## Decisão

`lib/common.sh`: `schema_block_impure` ganha parâmetro
(`schema_block_impure(regex_campos_proibidos)`), deixa de hardcodar
`description|example`. `lib/convencao.sh` ganha `padroes_linhas`,
`padrao_linha_por_id`, `padrao_ids_por_superficie(superficie)`,
`convencao_caminho_bate_glob`, `padrao_checar(id, texto)` -- 0=passa,
1=viola; `tipo=proibido` viola se o texto bate `valor=`;
`tipo=exigido-se` viola só se bate `gatilho=` e não bate `valor=`.
`superficie=` (vocabulário fixo do mecanismo: `edicao`,
`commit-mensagem`, `commit-diff`, `esquema-embutido`) decide qual
recorte de texto cada hook chamador usa -- a peça nunca decide sozinha
onde buscar o texto. `pre_edit_safety.sh` (itens 10/11) e
`pre_commit_hygiene.sh` (itens 1/3/3b/6/12) chamam as mesmas funções,
nas mesmas declarações.

## Consequências

- `bash -n` sem erro em `lib/common.sh`, `lib/convencao.sh`,
  `pre_edit_safety.sh`, `pre_commit_hygiene.sh`.
- Os dois itens antigos que eram autorizáveis via `AUTORIZO-TRAVA`
  (licença, item 6 de `pre_commit_hygiene.sh`; narrativa de commit,
  item 12) deixam de ser -- peça 5 trata toda declaração como fato
  mecânico, igual trailer e emoji, sem campo de exceção.
- Projeto hospedeiro sem nenhum `padrao:` declarado: nenhuma das quatro
  regras antigas é mais exigida por este módulo -- precisa ser
  redeclarada explicitamente.
- Teste ao vivo, nas quatro superfícies, numa sessão nova, ainda
  pendente -- ver `tasks.md`.
