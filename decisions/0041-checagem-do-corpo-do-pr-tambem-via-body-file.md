# 0041 — Checagem do corpo do PR também quando o comando usa --body-file

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0041 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* `pre_pr_description_check.sh` agora lê o arquivo de
verdade quando o comando usa `gh pr create --body-file <caminho>`, em
vez de pular a checagem -- fecha o limite registrado em
[decisions/0022](<0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>).

## Status

Aceito.

## Contexto

decisions/0022 já tinha considerado e descartado essa alternativa, na
época, pelo motivo de que resolver o caminho do arquivo exigiria saber
a pasta de onde o comando roda, "diferente do que o gancho já resolve
sozinho hoje". Isso deixou de ser verdade: outros ganchos deste módulo
(`pre_git_rules.sh`, por exemplo) já resolvem caminho relativo contra
o `cwd` do próprio comando, usando `resolve_path_string`
(`lib/common.sh`) -- mecanismo genérico, sem conhecer nome de projeto
nenhum, já comprovado em uso.

Um projeto hospedeiro real (NEXO) tinha, por causa desse limite, um
script próprio (`scripts/abrir-pr.sh`) que repetia essa mesma checagem
de cabeçalho antes de rodar `gh pr create --body-file`, especificamente
pra cobrir o buraco que este módulo deixava -- duplicação de lógica
que deveria morar só aqui, nunca espalhada pelo projeto hospedeiro.

Alternativas reais consideradas:

- **Manter o limite, documentá-lo melhor** -- descartada: o motivo
  original pra não resolver (falta de mecanismo de resolução de
  caminho) não existe mais; manter o limite só empurraria a lógica de
  volta pra cada projeto hospedeiro reinventar.
- **Ler o arquivo via `--body-file` resolvendo caminho relativo contra
  o `cwd` do comando, com `resolve_path_string`** -- escolhida: mesmo
  mecanismo já usado em outro gancho deste módulo, nenhum conhecimento
  novo de projeto ou ferramenta.

## Decisão

`pre_pr_description_check.sh`: ao encontrar `--body-file <caminho>` no
comando, extrai o caminho (tolera aspas), resolve contra `hook_cwd`
(absoluto se já vier absoluto, senão via `resolve_path_string`),
bloqueia se o arquivo não existir, e usa o conteúdo lido como texto de
origem pras quatro seções exigidas -- mesma checagem que já existia
pra `--body` direto, agora compartilhada entre os dois casos. Mensagem
de bloqueio deixa de citar `scripts/abrir-pr.sh` (nome de script
específico de um projeto, não cabe num gancho agnóstico).

## Consequências

- `bash -n` sem erro no arquivo.
- `scripts/abrir-pr.sh`, do projeto hospedeiro NEXO, deixa de ser
  necessário -- a checagem que ele reimplementava agora acontece aqui,
  pra qualquer projeto. Remoção dele é tarefa do projeto hospedeiro,
  fora deste módulo.
- Teste ao vivo (`gh pr create --body-file` de verdade, com corpo fora
  do modelo, confirmando bloqueio) -- ainda pendente, ver `tasks.md`.
