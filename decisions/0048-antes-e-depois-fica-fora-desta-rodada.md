# ADR 0048 — "Antes e depois" fica fora desta rodada

*Em resumo:* a checagem "antes e depois" em documento nunca versionado
(`pre_edit_safety.sh` item 12, `pre_commit_hygiene.sh` item 7) fica
fora da generalização desta rodada, sem mudança de comportamento --
depende de histórico de versionamento (`git log`), eixo ("conformidade
real vs. proxy") explicitamente fora de escopo desta rodada.

## Status

Substituído pelo ADR-0061.

## Contexto

Ao auditar linha por linha o inventário de itens mapeáveis às sete
peças, os itens 12/7 (linguagem de "antes e depois" num documento sem
nenhum commit no histórico) não aparecem na lista -- de propósito: as
sete peças resolvem "um padrão aparece ou não num recorte de texto
declarado", "um artefato depende de outro", "um estado transiciona",
"uma pergunta de julgamento dispara" -- nenhuma delas compara histórico
de versionamento por si só; peça 5 (padrão), a mais próxima, não tem
acesso a `git log` como parte da própria gramática.

Alternativas reais consideradas:

- **Estender peça 5 com uma superfície nova** (`superficie=historico-git`
  ou semelhante), condicionando o `gatilho=`/`valor=` a "documento sem
  commit no histórico" -- descartada: infla a gramática genérica por um
  único consumidor real, sem necessidade comprovada nesta rodada.
- **Manter a checagem exatamente como está, regex hardcoded, nos dois
  momentos (edição, commit), registrando a decisão de não tocar** --
  escolhida: o eixo "conformidade real vs. proxy" (quando um documento
  afirma algo que o próprio histórico de versionamento poderia
  confirmar ou contradizer) é explicitamente mais amplo que o escopo
  desta rodada.

## Decisão

Nenhuma mudança de código em `pre_edit_safety.sh` item 12 nem
`pre_commit_hygiene.sh` item 7.

## Consequências

- Nenhum teste necessário -- comportamento idêntico ao já existente
  antes desta rodada.
- Pendência de generalizar esta checagem (se algum dia entrar no
  escopo de "conformidade real vs. proxy") fica registrada aqui, não
  implícita.
