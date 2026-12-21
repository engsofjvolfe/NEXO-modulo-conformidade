# ADR 0041 — Comando vira artefato sem escopo, fecha o auto-portão do preview

*Em resumo:* um comando de teste isolado (ex.: subir/derrubar um
ambiente de preview) passa a ser mais um artefato (peça 2, extensão),
casado por regex contra o texto do comando `Bash` inteiro, em vez de
caminho -- sem escopo, sem `{escopo}`. `pre_preview_check.sh` e
`post_preview_track.sh` ganham, cada um, um auto-portão de uma linha
contra esse artefato tipo-comando, em vez de confiar só no filtro `if`
do `.claude/settings.json` (que falha aberto em comando composto -- ver
`pitfalls.md`).

## Status

Aceito.

## Contexto

`pre_preview_check.sh` reconhecia o comando de preview por um regex
fixo (`preview-up\.sh`) escrito direto no script, e a cascata interna
("isto é código?") usava um filtro de pasta hardcoded
(`grep -Ev '/docs/|/schemas/|/decisions/'`). `post_preview_track.sh`
não tinha nenhuma checagem própria -- confiava inteiramente no `if` do
`.claude/settings.json` (`Bash(*preview-up.sh*)`/`*preview-down.sh*`)
pra só logar o comando certo; gap confirmado: o mesmo `if` já é
conhecido por falhar aberto em comando composto/aninhado
(decisions/0011), e nada dentro do próprio script conferia de novo.

Alternativas reais consideradas:

- **Campo de configuração próprio, só pra "qual comando conta como
  preview"** -- descartada: duplicaria toda a máquina de
  casamento/dependência/frescor que peça 2 já resolve pra artefato de
  arquivo, só pra um caso especial de comando.
- **Comando vira artefato tipo-comando** (campo `comando=` em vez de
  `caminho=`, sem `{escopo}`) -- escolhida: reaproveita
  `artefatos_linhas`/`artefato_id`/`depende-de=` sem nenhuma segunda
  forma de "isso já foi tocado".

## Decisão

`lib/convencao.sh` ganha `artefato_e_comando` (tem campo `comando=`) e
`artefato_casar_comando` (stdout do primeiro id tipo-comando cujo
regex bate em algum lugar do texto do comando). `pre_preview_check.sh`:
`CMD_ID=$(artefato_casar_comando "$COMMAND"); [[ -z "$CMD_ID" ]] && exit 0`
substitui o regex fixo; a cascata interna resolve "é código?" via
`artefato_casar_caminho`, contando como código só o artefato cujo
`caminho=` termina em `/**` (catálogo do próprio projeto hospedeiro).
`post_preview_track.sh` ganha o mesmo auto-portão de uma linha antes de
gravar no log. `.claude/settings.json`: os `"if"` por nome de script
(`*preview-up.sh*`/`*preview-down.sh*`) removidos -- matcher genérico
`"Bash"`, mesmo precedente de decisions/0010/0011; a checagem de
verdade mora só dentro dos dois scripts, que já rodam depois do
`settings.json` carregado. As duas entradas separadas de
`post_preview_track.sh` (uma por `if` antigo) viram uma só, evitando
rodar o mesmo script duas vezes por chamada de `Bash`.

## Consequências

- `bash -n` sem erro em `lib/convencao.sh`, `pre_preview_check.sh`,
  `post_preview_track.sh`; `jq empty .claude/settings.json` sem erro.
- Projeto hospedeiro sem nenhum artefato tipo-comando declarado: os
  dois scripts saem (`exit 0`) sem checar nada -- recurso opcional,
  nunca obrigatório.
- Comando não-preview não aparece mais no log de preview, mesmo que o
  `if` do `settings.json` (agora inexistente) deixasse passar.
- Teste ao vivo contra um comando real, fora da própria sessão que
  escreveu esta correção, ainda pendente -- ver `tasks.md`.
