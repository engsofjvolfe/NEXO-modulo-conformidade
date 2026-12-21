# 0065 — Revisores enxergam o trabalho ainda não salvo

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0065 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* os revisores (`/revisar-pr` e os quatro assistentes)
enxergam tudo o que a tarefa mexeu, inclusive o que ainda não foi pro
commit. Assim podem rodar antes do commit, e a tarefa segue a ordem:
termina, revisores, ajuste, commit, PR. A branch usada como base é a
que o projeto declara como integração, não a branch padrão do remoto.

## Status

Aceito.

## Contexto

Os revisores usavam `git diff <base>...HEAD`, que só mostra o que já
foi pro commit -- a revisão só podia acontecer depois de um commit, e
todo ajuste pedido por ela virava commit novo da mesma tarefa. O PR
não é necessário pros revisores: ele existe pra aprovação de quem
conduz o trabalho. A base vinha de
`git symbolic-ref refs/remotes/origin/HEAD` -- achado em
[findings.md](<../docs/findings.md#2026-12-21-revisores-usavam-a-branch-padrao-do-remoto-como-base>):
no projeto de origem, esse valor aponta pra uma branch de tarefa
antiga, não pra branch de integração.

Alternativas reais:

- **Manter a revisão só sobre o que está em commit** -- descartada:
  obriga a revisão a vir depois do commit, e o ajuste depois dela vira
  commit novo da mesma tarefa.
- **Revisores olham só o que ainda não foi salvo** -- descartada: uma
  tarefa que já tem commit (ajuste pedido no PR, por exemplo) perderia
  o resto do que fez.
- **Uma lista única: commits da tarefa, mudança ainda fora do commit e
  arquivo novo fora do controle de versão** -- escolhida.
- Base: **branch padrão do remoto** -- descartada, não é a integração
  em todo projeto; **branch declarada com `papel=integracao`**, com a
  branch padrão do remoto só quando não há declaração -- escolhida.

## Decisão

`.claude/skills/revisar-pr/SKILL.md` e os quatro revisores
(`revisor-referencias-cruzadas`, `revisor-testes`,
`revisor-visao-de-conjunto`, `revisor-valores-fixos`) carregam a
biblioteca do módulo e usam `branch_integracao_da_tarefa` e
`tarefa_arquivos_alterados` (`lib/convencao.sh`,
[decisions/0064](<0064-versao-sobe-uma-vez-por-tarefa.md>)). O trecho
que carrega a biblioteca define `HOST_PROJECT_DIR` antes -- sem isso, a
declaração do projeto não é achada quando `CLAUDE_PROJECT_DIR` não
existe no terminal. Branch de integração vazia continua virando
pergunta a quem pediu a revisão.

## Consequências

- Teste isolado de `tarefa_arquivos_alterados`, repositório de teste
  depois de um rebase: lista o que a tarefa salvou em commit, o que
  ainda não foi salvo e o arquivo novo, e deixa de fora o documento
  que veio de outra tarefa pelo rebase.
- A checagem antes de abrir PR (revisão mais nova que a última
  edição, seção 3c) não muda: ajuste feito depois dos revisores pede
  uma nova rodada deles antes do PR.
- Confirmação ao vivo, com os revisores chamados de verdade numa
  sessão nova, pendente -- ver [tasks.md](../docs/tasks.md).
