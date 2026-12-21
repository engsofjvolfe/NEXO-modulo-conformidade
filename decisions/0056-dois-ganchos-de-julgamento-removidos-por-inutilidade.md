# ADR 0056 — Dois ganchos de julgamento removidos por inutilidade confirmada

*Em resumo:* o "checador geral" (gancho `agent` do evento `Stop`, que
relia todas as mensagens do usuário e conferia arquivo relido) e a
checagem de "termo técnico" (outro gancho `agent` do `Stop`) são
removidos por completo do módulo -- nunca foram pedidos pelo condutor
original, e o segundo já tinha sido testado e provado inútil. A
checagem de emoji já era incondicional (sem nuance de "intenção");
nenhuma mudança de código foi necessária ali.

## Status

Substituído pelo ADR-0060.

## Contexto

Revisão item a item, com o condutor desta rodada, de todo gancho de
julgamento ainda existente no evento `Stop`:

- **Checador geral:** "você nunca pediu isso, considera inútil." A
  parte dele que conferia sincronia de documento geral da raiz já é
  coberta mecanicamente pela peça 6 (sincronia de estado, existente
  desde a rodada anterior) -- sem perda real de cobertura ao remover o
  resto (releitura de toda mensagem do usuário, releitura de arquivo
  tocado contra a própria descrição).
- **Termo técnico:** "outro inútil que não serve nem nunca serviu pra
  nada, já provei e não ajuda."
- **Emoji:** checagem revisada (`stop_emoji_check.sh`, `has_emoji` em
  `lib/common.sh`) -- já é banimento incondicional, sem exceção de
  "emoji com propósito/intenção". Nenhuma mudança necessária.
- **Auditor final** e **conteúdo repetido entre documentos** (este
  último, julgamento C do gancho `Write|Edit`) continuam fazendo
  sentido -- ver decisions/0057, que troca só o MECANISMO de chamada
  dos dois, não a existência.

## Decisão

Removidos de `.claude/settings.json`: o gancho `agent` do "checador
geral" e o gancho `agent` de "termo técnico", inteiros, sem
substituto. Nenhuma referência a eles em `concept.md`/`architecture.md`
sobrevive a esta rodada.

## Consequências

- `python3 -m json.tool` sem erro em `.claude/settings.json`.
- `grep -c '"type": "agent"'` em `.claude/settings.json`: zero --
  nenhum gancho nativo tipo `agent` sobra no módulo depois desta ADR e
  de decisions/0057 (ver essa ADR pros dois que sobravam).
- Nenhum teste "ao vivo" cabe aqui -- é remoção, não comportamento
  novo a confirmar.
