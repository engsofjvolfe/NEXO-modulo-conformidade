# ADR 0052 — Pendência resolvida vira ponteiro, mecanizada por declaração

*Em resumo:* nova peça (a nona) -- `pendencia-resolvida:` -- confere,
no momento do commit, se todo item de pendência que passou de aberto
pra resolvido virou só um ponteiro curto (link + frase), nunca um
resumo duplicado da decisão. Fecha o item "Mecanizar a transição de
pendência resolvida" de `tasks.md`, antes deferido.

## Status

Aceito.

## Contexto

A convenção deste tipo de projeto (resumo neste próprio módulo,
`tasks.md`: "assim que uma pendência vira decisão de verdade, o item
aqui vira só um ponteiro pra ADR -- nunca um resumo paralelo") sempre
dependeu de quem edita lembrar sozinho -- nenhum gancho conferia isso.
A peça 3 (ponteiro-só-aponta) já resolve o problema de forma geral
("essa linha é link curto, ou resumo comprido?"), mas só se aplica a
um artefato inteiro (ex.: `handoff.md`); pendência resolvida é um caso
mais estreito -- só a linha que muda de `- [ ]` pra `- [x]` (ou
equivalente) precisa dessa forma, o resto do documento de pendências
pode ter texto livre.

Alternativas reais consideradas:

- **Reaproveitar a peça 3 (so-ponteiro=sim) no artefato de
  pendências inteiro** -- descartada: exigiria o documento de
  pendências inteiro ser só ponteiro, linha a linha, o que não é
  verdade (o resumo simples de cada item, enquanto aberto, é prosa
  livre por desenho -- só o ESTADO FINAL de um item recém-resolvido
  precisa virar ponteiro).
- **Checagem textual solta, sem declaração** (ex.: "toda linha com
  `[x]` maior que N caracteres bloqueia") -- descartada: marcador de
  item resolvido (`[x]`, ou outro formato) e o documento de pendências
  em si variam de projeto pra projeto -- exatamente o tipo de opinião
  que as outras oito peças já recusam embutir no código.

## Decisão

Bloco `<!-- conformidade-pendencias-resolvidas-inicio/fim -->`, com
`pendencia-resolvida: <id> quando=<id-artefato-de-caminho>
marcador=<regex>`. Tempo de commit: compara o conteúdo antigo (`HEAD`)
com o novo (staged) de cada arquivo que bate com o template de
`quando=`; toda linha do novo que bate com `marcador=` e não existia,
idêntica, no antigo, é "item recém-resolvido" -- passa pela mesma
checagem de forma que `linha_ponteiro_violada` (`lib/common.sh`, já
usada pela peça 3) aplica: bullet sem link markdown e mais de 200
caracteres viola. Reaproveita a função existente, nunca duplica a
regex. Ligada em `dispatch_pretooluse.sh`, seção de higiene de commit.

## Consequências

- `bash -n` sem erro em `lib/convencao.sh` e `dispatch_pretooluse.sh`
  depois da mudança.
- Teste isolado, contra um repositório Git sintético: item marcado
  resolvido com resumo longo sem link (256 caracteres) -- detectado,
  devolvendo caminho, id e a linha exata; item marcado resolvido com
  ponteiro curto e link markdown -- não acusa nada. Nenhum dos dois
  casos testado dentro do fluxo real de um commit via Claude Code
  (mesma limitação de sempre, ver `tasks.md`).
- Projeto hospedeiro sem nenhuma declaração desta peça: nenhuma
  checagem aciona -- documento de pendências sem forma de ponteiro
  exigida continua livre, como já era antes desta ADR.
