# 0058 — Isolamento do formato de entrada da ferramenta de IA hospedeira

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0058 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* nenhum gancho, fora de `lib/common.sh`, chama mais
`field()` com o caminho de JSON específico do formato de entrada do
Claude Code (`.tool_input.command`, `.cwd`, etc.). Toda leitura desse
tipo passa por uma função com nome genérico (`hook_command`,
`hook_cwd`, ...), definida uma vez só em `lib/common.sh` -- se este
módulo um dia precisar reconhecer outra ferramenta de IA, com outro
formato de entrada, só essas funções (e `read_input`/`read_statusline_input`)
precisam mudar, nenhum dos outros vinte e poucos scripts.

## Status

Aceito.

## Contexto

O `README.md` deste módulo já declara, desde a origem: "os scripts em
si são shell comum, só o jeito de ligá-los a cada momento do trabalho
(`.claude/settings.json`) depende do Claude Code" -- ou seja, a
intenção sempre foi ter só um ponto de acoplamento à ferramenta,
nunca espalhado. Na prática, isso não era assim: todo script de
gancho chamava `field()` direto com o caminho exato do campo no JSON
que o Claude Code manda (`field '.tool_input.command'`, `field
'.cwd', etc.) -- o nome do campo, específico desse formato, vazava pra
dentro de cada script, mesmo a função `field()` em si já estando
isolada dentro de `lib/common.sh`.

Alternativas reais consideradas:

- **Deixar como estava, só documentando a limitação** -- descartada:
  contraria o que o `README.md` já promete, e qualquer tentativa real
  de rodar este módulo com outra ferramenta de IA exigiria caçar e
  trocar o nome de campo em cada um dos mais de vinte arquivos.
- **Uma função genérica só, recebendo o nome do campo genérico como
  parâmetro** (ex.: `hook_field "command"`) -- descartada: ainda exige
  que quem chama saiba o vocabulário de campo certo, e perde a
  checagem de erro de digitação que uma função nomeada dá de graça
  (typo num parâmetro string só falha em silêncio).
- **Uma função nomeada por campo genérico** (`hook_command`,
  `hook_cwd`, `hook_file_path`, etc.), todas definidas uma vez em
  `lib/common.sh`, chamando `field()` com o caminho real por dentro --
  escolhida: isola o conhecimento do formato real num lugar só, com
  nome de função claro no ponto de uso, sem exigir mudar a assinatura
  de chamada em cada script.

## Decisão

`lib/common.sh` ganha dezoito funções novas (`hook_tool_name`,
`hook_command`, `hook_file_path`, `hook_new_content`,
`hook_old_string`, `hook_new_string`, `hook_cwd`,
`hook_transcript_path`, `hook_worktree_name`,
`hook_new_worktree_name`, `hook_exit_code`, `hook_read_offset`,
`hook_read_limit`, `hook_search_path`, `hook_search_pattern`,
`hook_last_assistant_message`, `hook_user_prompt`,
`hook_worktree_path`) e uma função nova pro formato diferente do
evento de linha de status (`read_statusline_input`, com variáveis
`STATUSLINE_*`). Todo gancho que antes chamava `field()` direto com um
caminho de JSON passa a chamar a função correspondente.

## Consequências

- `bash -n` sem erro em todos os vinte e poucos scripts tocados.
- Confirmado por leitura de código: nenhuma chamada a `field()` com
  caminho de JSON cru sobra fora de `lib/common.sh` (checado em todo
  `.claude/hooks/*.sh`).
- Teste ao vivo de que o comportamento de cada gancho continua
  idêntico ao de antes desta mudança -- ainda pendente, ver
  `tasks.md`.
- Fora do escopo desta ADR: a parte de `.claude/settings.json` que
  liga cada gancho a um evento nomeado (`PreToolUse`, `Stop`, etc.)
  continua específica do Claude Code, de propósito -- é exatamente a
  "única peça presa à ferramenta" que o `README.md` já descrevia.

## Nota de acompanhamento, 21-12-2026

*Em resumo:* esta decisão nasceu com o número 0040 numa das duas versões paralelas do módulo; na junção das duas, ganhou o número 0058 (o 0040 já era de outra decisão).

*Em detalhe técnico:* os tradutores `hook_*` continuam em `lib/common.sh`, sem mudança; os ganchos que os chamam passaram a ser os dois despachantes (`dispatch_pretooluse.sh`, `dispatch_posttooluse.sh`) e os demais scripts por evento -- ver [decisions/0060](<0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>).
