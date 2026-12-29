# 0069 — Vigias do git acham a biblioteca pela própria pasta

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0069 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* os vigias nativos do git (`pre-push` e `pre-rebase`,
que protegem as branches declaradas, e `pre-commit`) acham a
biblioteca do módulo
pela pasta onde eles mesmos estão, dentro do módulo. Não dependem de
arquivo nenhum do projeto pra isso, e por isso valem em qualquer pasta
de trabalho de tarefa.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-vigias-do-git-sem-efeito-nas-pastas-de-trabalho-de-tarefa>):
os dois vigias procuravam a biblioteca dentro do projeto ou por um
marcador de instalação gravado no projeto. Numa pasta de
trabalho de tarefa (worktree), o marcador só existe se o projeto o
listar entre os arquivos ligados a cada pasta nova; sem a biblioteca,
os dois vigias deixavam passar, sem aviso, envio forçado e rebase de
branch protegida.

Alternativas reais:

- **Exigir que cada projeto liste o marcador entre os arquivos ligados
  a cada pasta de trabalho** -- descartada: obriga todo projeto a
  configurar uma coisa a mais, só pro módulo funcionar.
- **Guardar o caminho do módulo na configuração local do git do
  projeto** -- descartada: continua sendo um estado do projeto, gravado
  na instalação, pra uma informação que o próprio vigia já tem.
- **O vigia acha a biblioteca pela própria localização** (o git chama
  o vigia na pasta do módulo, via `core.hooksPath`) -- escolhida; mesmo
  caminho que `scripts/hooks/pre-commit` já usava
  ([decisions/0064](<0064-versao-sobe-uma-vez-por-tarefa.md>)).

## Decisão

`scripts/hooks/pre-push`, `scripts/hooks/pre-rebase` e
`scripts/hooks/pre-commit` acham a biblioteca em `../../ganchos/lib`,
relativo à própria pasta, sem outro lugar de procura.

## Consequências

- Teste num projeto de teste genérico com `main` declarada protegida,
  de dentro de uma pasta de trabalho de tarefa sem o marcador: a versão
  anterior dos dois vigias deixava passar envio forçado e rebase da
  `main`; a nova barra os dois, e continua deixando passar envio normal
  e rebase da branch da própria tarefa.
- Confirmação ao vivo, num envio e num rebase de verdade, pendente --
  ver [tasks.md](../docs/tasks.md).

## Nota de acompanhamento, 28-12-2026

*Em resumo:* `commit-msg` também acha a biblioteca pela própria pasta, sem leitor próprio.

*Em detalhe técnico:* ver [decisions/0076](<0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).
