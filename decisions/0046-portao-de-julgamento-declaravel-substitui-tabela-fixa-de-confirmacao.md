# ADR 0046 — Portão de julgamento declarável substitui tabela fixa de confirmação

*Em resumo:* `portao:` (bloco
`<!-- conformidade-portoes-julgamento-inicio/-fim -->`, peça 7)
generaliza os quatro pontos de julgamento hoje hardcoded em
`pre_edit_safety.sh` (itens 13, 14/15, 16, 17 no modo julgamento) e
`pre_commit_hygiene.sh` (item 13) numa declaração só, com
pergunta/frase de confirmação livres, escolhidas pelo projeto --
consequência direta e obrigatória: a tabela fixa `CONFIRMATION_PHRASES`
de `user_prompt_submit.sh` (cinco pares escritos à mão) é substituída
por um laço sobre `portoes_frases_declaradas()`, sem o que peça 7 nunca
teria onde gravar a confirmação de uma frase declarada por um projeto
hospedeiro.

## Status

Aceito.

## Contexto

Quatro pontos deste módulo pedem confirmação explícita de quem conduz
a sessão, nunca decidem sozinhos: achado sem registro em
`pitfalls.md`/`findings.md` (item 13); escolha real sem ADR em
`decisions/` (itens 14/15); tom pessoal em documento que deveria ser
fato direto (item 16); ponteiro-só-aponta no modo julgamento (item 17,
cross-referenciado com peça 3, ver decisions/0042). Cada um tinha a
própria pergunta/frase de confirmação fixa no código, e a lista de
cinco pares em `user_prompt_submit.sh` também era fixa -- nenhum dos
dois lados (pergunta, frase) podia ser escolhido pelo projeto
hospedeiro sem editar este módulo.

Alternativas reais consideradas:

- **Manter cada ponto com pergunta/frase própria, só generalizando o
  gatilho de caminho** -- descartada: continua travando pergunta e
  frase no código deste módulo, quebra de agnosticismo igual às demais
  peças.
- **Declaração única (`portao:`), com `gatilho=` (tempo de edição,
  template de caminho igual peça 2) ou `gatilho-contagem=` (tempo de
  commit, conta arquivos staged por escopo) e `pergunta=`/`confirmacao=`
  livres** -- escolhida: cobre os quatro pontos reais, incluindo o caso
  "conta mais de um arquivo do mesmo escopo" (item 13 de
  `pre_commit_hygiene.sh`), que não é um evento de caminho único.
- **`salvo-se-tocado=`/`gatilho-exceto=` como extensões além da frase
  literal da peça** -- necessárias pra preservar fidelidade ao
  comportamento real (suprimir pergunta já respondida por outro
  artefato tocado; excluir caminho que também bate com um artefato de
  exceção, ex.: o arquivo de investigação na checagem de tom pessoal).

## Decisão

`lib/convencao.sh` ganha `portoes_linhas`, `portao_por_id`,
`portao_gatilho_tipo` (`"caminho"` | `"contagem"`),
`portao_casar_arquivo` (vários portões podem disparar juntos, ao
contrário de artefato -- não é "primeiro que bate vence"),
`portao_suprimido` (`salvo-se-tocado=` satisfeito no mesmo escopo),
`portao_contagem_excedida` (conta arquivos staged batendo com
`gatilho-contagem=`, por escopo, contra `minimo=`), `portao_confirmado`,
`portoes_frases_declaradas`. `pre_edit_safety.sh` (itens 13/14-15/16
fundidos num laço sobre `portao_casar_arquivo`; item 17
cross-referenciando por id) e `pre_commit_hygiene.sh` (item 13,
`gatilho-contagem=`) consomem a declaração. `user_prompt_submit.sh`:
`CONFIRMATION_PHRASES` removida, substituída por `while read` sobre
`portoes_frases_declaradas()` -- mesmo corpo de laço, mesma tolerância
de vírgula (`sed -E 's/, /,? */g'`).

## Consequências

- `bash -n` sem erro em `lib/convencao.sh`, `pre_edit_safety.sh`,
  `pre_commit_hygiene.sh`, `user_prompt_submit.sh`.
- Item 16 (tom pessoal) perde o pré-filtro de frases suspeitas que
  existia antes da pergunta disparar: `portao:` não tem campo de
  conteúdo (só `gatilho=`/`gatilho-exceto=`, caminho), então a pergunta
  passa a disparar em qualquer edição que bata o gatilho amplo do
  escopo (exceto o artefato de exceção declarado em `gatilho-exceto=`),
  não só quando uma frase específica aparece -- consequência aceita de
  tratar o conteúdo como julgamento puro, nunca mecânico, nesta peça.
- Vários portões podem disparar juntos na mesma edição -- comportamento
  já real hoje (itens 13/14-15/16 coexistindo), preservado de
  propósito, não efeito colateral novo.
- Projeto hospedeiro sem nenhum `portao:` declarado: nenhuma pergunta
  de julgamento é feita por este módulo -- precisa ser redeclarada.
- Teste ao vivo, nas duas formas de gatilho (caminho, contagem), numa
  sessão nova, ainda pendente -- ver `tasks.md`.
