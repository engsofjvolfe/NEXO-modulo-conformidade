# ADR 0055 — Dependência de escrita (peça 2) distingue-se de dependência de leitura

*Em resumo:* campo novo, `depende-de-escrita=`, na mesma declaração
`artefato:` -- exige que o artefato-pai tenha sido de fato ESCRITO
(Write/Edit bem-sucedido) nesta sessão antes de editar o filho, nunca
só lido fresco. Convive com `depende-de=` (só leitura), nunca o
substitui.

## Status

Aceito.

## Contexto

O condutor desta rodada apontou um caso real que `depende-de=`
sozinho não cobre: um projeto pode exigir que uma etapa do próprio
fluxo seja EFETIVAMENTE FEITA (escrita) antes da próxima, não só
revisitada por leitura -- por exemplo, uma etapa que, por natureza do
projeto, quase sempre precisa de algum ajuste quando a etapa seguinte
muda. `depende-de=` (leitura fresca) já cobre a ORDEM mecânica de
quando algo PODE ser escrito; não cobre "e se a etapa anterior
precisava mesmo ser escrita e não foi?" -- isso é julgamento (decidir
se a escrita "era necessária" exige entender o conteúdo), mas o FATO
objetivo "foi escrito nesta sessão, sim ou não" não é.

Alternativas reais consideradas:

- **Resolver isso só com um portão de julgamento (peça 7)** --
  descartada como única resposta: um portão pergunta, mas não há fato
  mecânico barrando enquanto a resposta não vem; o condutor quer a
  trava mecânica primeiro (barra na hora, cita o que falta), com a
  pergunta/justificativa entrando só depois, via `AUTORIZO-TRAVA`, no
  mesmo padrão já usado em toda outra trava deste módulo.
- **Reaproveitar `synthesis_fresh_bytes` (leitura) pra também contar
  escrita** -- descartada: misturaria duas chaves de estado diferentes
  (bytes lidos vs. edição feita) numa função só, tornando mais difícil
  auditar qual das duas um bloqueio real está exigindo.

## Decisão

Campo `depende-de-escrita=<id>[,<id>...]` em `artefato:` (peça 2).
Função nova em `lib/convencao.sh`, `artefato_pai_nao_escrito`,
espelhando `artefato_pai_nao_fresco` -- mesma assinatura, mesmo
padrão de retorno -- mas reaproveitando a marca de edição que
`artefato_ultimo_do_escopo_violado` já usa (`synthesis_age
"edicao.<escopo>.<id>"`, setada em `dispatch_posttooluse.sh` a cada
Write/Edit bem-sucedido), nunca inventando um registro novo. Ligada em
`dispatch_pretooluse.sh`, mesmo tempo (PreToolUse, editar o próximo
passo) e mesmo tempo de commit (segunda camada, igual
`depende-de=` já tem) que a checagem de leitura -- as duas rodam
independentes, cada uma só dispara se o campo correspondente existir
na declaração.

## Consequências

- `bash -n` sem erro em `lib/convencao.sh` e `dispatch_pretooluse.sh`.
- Teste isolado: declarado `artefato: filho caminho=x/{escopo}/filho.md
  depende-de-escrita=pai` e `artefato: pai caminho=x/{escopo}/pai.md`,
  sem nenhuma edição de `pai` registrada na ficha da sessão,
  `artefato_pai_nao_escrito` devolveu `pai <caminho-resolvido>`; com
  `edicao.<escopo>.pai` setado (simulado direto na ficha), devolveu
  vazio. Leitura fresca de `pai`, sem edição, continuou devolvendo
  violação -- confirma que ler não basta, igual pedido.
- Nenhum teste dentro do fluxo real de uma ferramenta do Claude Code
  (mesma limitação de sempre, ver pitfalls.md).
- Mensagem de bloqueio sempre aceita `AUTORIZO-TRAVA: <motivo>` --
  decidir que a escrita "não era necessária desta vez" continua sendo
  julgamento de quem conduz a sessão, nunca do mecanismo.
