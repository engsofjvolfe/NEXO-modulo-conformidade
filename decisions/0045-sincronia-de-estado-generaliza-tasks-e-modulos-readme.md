# ADR 0045 — Sincronia de estado generaliza tasks e módulos/README

*Em resumo:* `sincronia:` (bloco
`<!-- conformidade-sincronia-estado-inicio/-fim -->`, peça 6)
generaliza as duas sincronias hoje hardcoded em
`pre_edit_safety.sh`/`pre_commit_hygiene.sh` -- "módulo novo precisa de
linha em README" (itens 7/10) e "pendência marcada em TASKS.md exige
acompanhar junto" (itens 8/11) -- numa única declaração
(`quando=<id-artefato> toca=<caminho-fixo> [sinal=<regex>]`), lida pela
mesma função central nos dois momentos (edição, commit).

## Status

Aceito.

## Contexto

As duas regras resolviam a mesma pergunta de fundo -- "este artefato
muda de vazio pra não-vazio (ou o contrário), e isso exige que outro
arquivo fixo já tenha sido tocado junto" -- cada uma com o próprio
bloco de código, hardcoded a `modulos/README.md` e `TASKS.md` (raiz),
sem generalização nenhuma, e duplicada entre o momento da edição e o
momento do commit.

Alternativas reais consideradas:

- **Manter os dois blocos de código separados, só parametrizando o
  nome do arquivo-alvo por constante** -- descartada: continua
  exigindo editar código deste módulo pra declarar uma sincronia nova,
  e não resolve a duplicação entre edição e commit.
- **Declaração única (`sincronia:`), com `quando=` referenciando o id
  de um artefato (peça 2) e `toca=` como caminho fixo (sem `{escopo}` --
  o destino normalmente é um índice/arquivo único da raiz); `sinal=`
  opcional decide o que conta como "vazio"** -- escolhida: cobre os
  dois casos reais (existência, pra módulo novo; conteúdo batendo um
  padrão, pra pendência de `TASKS.md`) com a mesma gramática, e os dois
  momentos (edição, commit) chamam a mesma função central, só trocando
  a origem de old/new.

## Decisão

`lib/convencao.sh` ganha `sincronias_linhas`,
`sincronia_destino_pendente(linha, old_texto, new_texto)` (aplica
`sinal=` se presente, senão vazio/não-vazio por existência/tamanho;
transição bidirecional) e `sincronia_pendentes_para_arquivo(caminho_rel, old_texto, new_texto)`
(resolve `quando=` via `artefato_casar_caminho`, roda a função acima
pra cada linha de sincronia que bate com o id resolvido).
`pre_edit_safety.sh` (itens 7/8 fundidos) chama com old=disco
atual/`old_string`, new=`content`/`new_string`; `pre_commit_hygiene.sh`
(itens 10/11 fundidos) chama com old=`git show HEAD:$f`, new=`git show :$f`.
`modulos/README.md` e `TASKS.md` (raiz) somem do código deste módulo
como caso especial -- viram, no arquivo de instruções do projeto
hospedeiro, um `toca=` de peça 6 declarado pelo próprio projeto.

## Consequências

- `bash -n` sem erro em `lib/convencao.sh`, `pre_edit_safety.sh`,
  `pre_commit_hygiene.sh`.
- Peça 6 com `sinal=` ausente trata "arquivo não existe" como "vazio"
  -- correto pro caso de módulo novo; projeto que queira semântica
  diferente (ex.: "vazio" = arquivo só com cabeçalho) precisa declarar
  `sinal=` explicitamente.
- Projeto hospedeiro sem nenhum `sincronia:` declarado: nenhuma das
  duas regras antigas é mais exigida -- precisa ser redeclarada.
- Teste ao vivo, nos dois momentos (edição, commit), numa sessão nova,
  ainda pendente -- ver `tasks.md`.
