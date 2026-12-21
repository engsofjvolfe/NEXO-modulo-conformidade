# Contribuindo com este repositório

<!-- doc-type: readme -->

Regras de como uma mudança entra neste repositório -- este projeto usa,
nele mesmo, os vigias que ele fornece: as regras abaixo estão
declaradas em [`.claude/regras-proprias.md`](.claude/regras-proprias.md)
e são checadas mecanicamente pelos ganchos de `.claude/hooks/`
(e por `scripts/hooks/commit-msg`, quando ligado), não é só um
combinado escrito sem garantia.

## Branch e mesclagem

- Nunca commitar direto em `main` -- toda mudança nasce numa branch de
  tarefa (`git checkout -b nome-da-tarefa main`), commitada lá, depois
  trazida de volta com `git merge --no-ff nome-da-tarefa`. Bloqueado
  mecanicamente, sem exceção possível (nem com `AUTORIZO-TRAVA`).
- Mensagem do commit de mesclagem: só `Mescla nome-da-branch`, nada
  além disso -- o detalhe completo já mora no(s) commit(s) de trabalho
  que a mesclagem traz junto, visíveis logo abaixo dela em `git log`.

## Mensagem de commit (de trabalho, não de mesclagem)

- Sempre em português.
- Título curto na primeira linha, no imperativo (ex.: "Corrige X",
  "Cria Y"), sem prefixo tipo `docs:`/`fix:`.
- Corpo, quando precisar de detalhe, como lista de itens objetivos
  (`- ...`) -- nunca narrativa em prosa corrida.
- Nunca conta a jornada de investigação -- descreve o fato final.
  Julgado em todo commit por um agente, que também olha os documentos
  do commit (tom de correção ou versão subindo de novo dentro da mesma
  tarefa) -- ver `.claude/settings.json` e
  [decisions/0066](decisions/0066-projeto-chama-o-modulo-nada-copiado.md).
- **Nunca** leva a linha `Co-Authored-By: Claude ...` (ou similar) --
  omitida por completo, sempre. Bloqueado mecanicamente, sem exceção
  possível.
- Nunca emoji, nem na mensagem nem em nenhum arquivo do commit.
  Bloqueado mecanicamente.

## Licença

Ver [README.md, Licença](README.md#licença).
