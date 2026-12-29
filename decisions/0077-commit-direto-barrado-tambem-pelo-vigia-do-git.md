# 0077 — Commit direto em branch protegida barrado também pelo vigia do git

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0077 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* commit direto numa branch protegida passa a ser barrado
também pelo próprio git, em qualquer commit, feito pela IA ou não. A
frase de exceção da pessoa continua valendo, mas só pro commit que a IA
foi fazer naquela conversa, uma vez.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-28-commit-direto-em-branch-protegida-passava-pelo-git>):
só `antes-da-acao.sh`, seção 3b, barrava commit direto, pelo texto do
comando da IA; nenhum vigia do git conferia isso, embora a peça 8 diga
que a regra vale também fora da ferramenta de IA. A frase
`AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA`
([decisions/0037](<0037-excecao-para-sobrescrever-develop-ou-main.md>))
só existia do lado da IA: um vigia do git absoluto anularia a exceção.

Alternativas reais:

- **Vigia absoluto, sem a frase** -- descartada: anula a exceção de
  0037, que a pessoa pediu.
- **Aceitar a frase registrada em qualquer sessão** -- descartada: o
  vigia não sabe de onde vem o commit, e a frase fica gravada até a
  próxima mensagem da pessoa naquela sessão; uma sessão aberta, ou
  fechada à força, deixaria passar commit direto de qualquer lugar, por
  tempo indefinido.
- **A frase libera o commit que a IA foi fazer, uma vez** -- escolhida:
  é o mesmo princípio da liberação presa à ação
  ([decisions/0073](<0073-liberacao-presa-a-trava-e-a-uma-acao.md>)).
- **Vigiar toda mudança de ref da branch** (`reference-transaction`) --
  fora desta rodada: pega também cherry-pick, revert e `am`, mas muda o
  comportamento de toda operação de git na pasta principal, e a pessoa
  não teria como pular.

## Decisão

- `commit_direto_em_branch_protegida` (`lib/convencao.sh`, peça 8)
  decide pelo estado do git: a branch atual é protegida, já tem commit e
  não há mesclagem em andamento (`MERGE_HEAD`). A seção 3b e
  `scripts/hooks/pre-commit` usam a mesma função.
- Do lado da IA, com a frase valendo na sessão, a seção 3b anota, na
  pasta da sessão, a branch e o commit em que ela está
  (`commit_direto_liberar`). O `pre-commit` aceita só o commit com essa
  anotação, de qualquer sessão, se a frase ainda vale na mesma sessão, e
  gasta a anotação (`commit_direto_liberado`), registrando em
  `overrides.log`. A próxima mensagem da pessoa apaga a anotação.
- Fora da IA, sem anotação, o vigia barra; quem decide uma exceção ali é
  a pessoa, por conta própria. A mensagem não sugere pular o vigia
  ([decisions/0075](<0075-regras-protegidas-e-conferencias-do-git.md>)).
- Sem bloco `chamada` com `estado:`, não há sessão: o vigia barra.
- `pasta_de_estado` (`lib/common.sh`) dá a pasta de estado sem bloquear
  nem criar pasta, pra `iniciar_estado`, `scripts/consulta.sh` e os
  vigias.

## Consequências

- Passam o primeiro commit de um repositório (ver
  [decisions/0078](<0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>))
  e o commit que termina uma mesclagem.
- Cherry-pick e revert sem conflito, `am`, `merge --ff-only` e
  `pull --ff-only` gravam commit sem passar pelo `pre-commit` (ver
  [pitfalls.md](<../docs/pitfalls.md#2026-12-28-operacoes-do-git-que-gravam-commit-sem-pre-commit>));
  nenhum vigia novo nesta rodada.
- Anotação feita pra um commit que não chegou a rodar continua valendo
  pra aquele mesmo commit, só enquanto a frase vale na sessão.
- Do lado da IA, o commit continua reconhecido pelo texto `git commit`;
  `git -C <pasta> commit` não é reconhecido ali, e o vigia do git barra.
- Na bateria do grupo, 531 casos, com a operação de cada vigia conferida na prática; 55 versões quebradas de propósito, todas pegas. Bateria final, rodada depois de juntar todos os itens, num projeto de teste descartável com uma ferramenta inventada: 251 casos (15 de reprodução, 59 de comportamento, 7 de controle, 156 gerados com o esperado calculado pela construção de cada caso e 14 iguais à versão anterior), todos certos; a versão anterior falha em 123, só nos casos dos itens. 39 de 39 versões do código quebradas de propósito foram pegas.
- Confirmação ao vivo num projeto hospedeiro pendente -- ver
  [tasks.md](../docs/tasks.md).
