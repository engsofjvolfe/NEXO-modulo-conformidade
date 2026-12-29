# 0037 — Exceção para sobrescrever develop ou main

Até aqui, reescrever histórico ou commitar direto em `develop`/`main`
não tinha exceção nenhuma -- nem `AUTORIZO-TRAVA` liberava. Isso
protegia bem contra engano, mas não dava nenhum jeito de a pessoa que
conduz a sessão, deliberadamente, autorizar essa ação quando ela é
mesmo necessária. Esta decisão cria uma frase própria,
`AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN: <motivo real>`, separada de
`AUTORIZO-TRAVA`, que libera só esses dois pontos.

## Status

Aceito.

## Contexto

`pre_git_rules.sh`, pontos 1 e 1b, bloqueavam reescrita de histórico e
commit direto em `develop`/`main` sem checar `is_authorized` nem
qualquer outra confirmação -- texto do próprio bloqueio dizia "não há
AUTORIZO-TRAVA que libere isso". Pedido direto, do projeto hospedeiro
(NEXO): precisa existir uma exceção real, que só a pessoa conduzindo a
sessão possa conceder -- nunca automática, nunca decidida por quem
está sendo fiscalizado.

Alternativas reais consideradas:

- **Deixar `AUTORIZO-TRAVA` liberar esses dois pontos também** --
  descartada: essa frase já libera um volume grande de checagem de
  rotina (merge sem PR, branch fora de worktree, releitura, etc.);
  usá-la também pra ação mais grave e mais difícil de desfazer deste
  projeto a deixaria fácil demais de soltar sem pensar, inclusive por
  hábito de já ter usado a mesma frase várias vezes na mesma sessão
  por motivo trivial.
- **Exigir confirmação fora do chat (ex.: editar um arquivo à mão)** --
  descartada: quebra o fluxo normal de trabalho (tudo pelo chat),
  sem ganho real de segurança -- continuaria sendo só texto escrito
  por quem conduz a sessão, só que num lugar mais incômodo.
- **Frase própria, mais longa, com a mesma proteção contra abuso já
  usada em `AUTORIZO-TRAVA`** (rejeita o placeholder `<motivo>` do
  exemplo, rejeita reticências sem conteúdo real no início) --
  escolhida: mesmo princípio já validado (decisions/0016), frase
  deliberadamente mais longa e mais rara de digitar sem querer, nunca
  reaproveitada em nenhum outro ponto do sistema.

## Decisão

`user_prompt_submit.sh`: novo bloco, no mesmo formato do bloco
`AUTORIZO-TRAVA` (mesma checagem contra placeholder/reticências sem
motivo real), reconhece `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN:
<motivo>` e grava numa confirmação pontual própria
(`${CONFIRM_DIR}/sobrescrever-develop-main`), separada do
`AUTH_FILE` geral -- nunca libera mais nada além dos dois pontos
citados.

`pre_git_rules.sh`, pontos 1 e 1b: em vez de bloquear sempre, checam
`confirmation_confirmed "sobrescrever-develop-main"` antes -- libera
só quando essa confirmação específica está presente, registrando o
motivo em `overrides.log` (mesmo padrão de auditoria já usado em
qualquer liberação deste projeto).

`FRASES-DE-CONFIRMACAO.md`: nova linha na tabela, com nota explícita
de que `AUTORIZO-TRAVA` continua não liberando esses dois pontos --
para quem só olhar a tabela por cima não presumir o contrário.

## Consequências

- `bash -n` sem erro em `pre_git_rules.sh` e `user_prompt_submit.sh`.
- A proteção continua "sem exceção automática" -- a frase só é aceita
  quando digitada por quem conduz a sessão, nunca por mim, e nunca
  reconhecida se vier de dentro de uma ferramenta que eu chamo (mesma
  regra já documentada em `FRASES-DE-CONFIRMACAO.md` pra toda frase
  deste tipo).
- Teste ao vivo desta liberação específica (confirmar que a frase
  realmente destrava os pontos 1 e 1b, numa sessão nova) segue como
  pendência em `tasks.md` -- mesma limitação já registrada em
  `pitfalls.md` (a sessão que escreve o gancho não vê a configuração
  recarregar sozinha nela mesma).

## Nota de acompanhamento, 28-12-2026

*Em resumo:* a frase libera também, no vigia do git (`pre-commit`), o commit direto que a IA foi fazer naquela sessão, uma vez.

*Em detalhe técnico:* ver [decisions/0077](<0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>).
