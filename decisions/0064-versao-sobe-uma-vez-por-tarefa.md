# 0064 — Versão sobe uma vez por tarefa

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0064 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* dentro da mesma tarefa, um documento sobe de versão uma
única vez. Ajuste depois disso -- com commit ou PR já enviado, depois
dos revisores, ou depois de um rebase -- não pede versão nova.
Documento que nasceu na tarefa não é cobrado. A trava de versão, que
roda em cada commit, compara com o começo da própria tarefa, nunca com
o último commit.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-trava-de-versao-exigia-versao-nova-dentro-da-mesma-tarefa>):
`scripts/hooks/pre-commit` comparava cada documento com o último
commit. Todo commit novo da mesma tarefa que tocasse um documento já
versionado nela exigia outra subida de versão, e um documento nascido
na tarefa passava a ser cobrado a partir do segundo commit. Isso
contraria a regra do projeto de origem -- mesma tarefa não sobe versão
nem leva tom de correção -- e o julgador de edição dele, que barra
versão subindo sem tarefa nova: as duas travas exigiam o contrário uma
da outra.

Alternativas reais:

- **Manter a comparação com o último commit e pular a trava com
  `--no-verify` nos ajustes** -- descartada: tira a trava inteira do
  commit, inclusive a parte certa.
- **Comparar com a ponta atual da branch de integração** --
  descartada: depois que outra tarefa entra na integração, a diferença
  passa a misturar o trabalho dela com o desta.
- **Guardar, num arquivo de estado, quais documentos já subiram de
  versão em cada tarefa** -- descartada: estado à parte, que precisa
  sobreviver a sessão nova e a rebase; o histórico da própria branch
  já guarda isso.
- **Comparar com o ponto onde a branch da tarefa saiu da branch de
  integração** -- escolhida: é o começo da própria tarefa; tudo o que
  a tarefa fez está entre esse ponto e o commit atual, e o ponto
  acompanha o rebase sozinho.

## Decisão

- `lib/convencao.sh` ganha `branch_integracao_da_tarefa` (a branch com
  `papel=integracao`, peça 8; sem declaração, a branch padrão do
  remoto), `tarefa_inicio` (o ponto onde a tarefa saiu dela, versão do
  remoto primeiro) e `tarefa_arquivos_alterados` (usada pelos
  revisores, [decisions/0065](<0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md>)).
- `scripts/hooks/pre-commit` carrega a biblioteca (pela própria pasta
  do gancho, depois pelo marcador de instalação) e compara cada
  documento entre `tarefa_inicio` e o que vai pro commit: documento
  ausente no começo da tarefa não é cobrado; versão que já subiu em
  qualquer commit da tarefa aparece nessa diferença e satisfaz a
  trava. Sem branch de integração, ou commitando nela mesma, a
  comparação continua sendo com o último commit.

## Consequências

- Teste isolado, repositório de teste com branch de integração
  declarada, oito cenários certos: mudar documento antigo sem subir
  barra; subir uma vez passa; ajuste seguinte na mesma tarefa passa;
  ajuste em documento nascido na tarefa passa; depois de um rebase,
  ajuste no que a tarefa já versionou passa e mudança sem subir num
  documento que veio de outra tarefa barra; na própria branch de
  integração, mudar sem subir barra. A versão anterior do gancho
  barrava três desses cenários certos.
- O tom de correção continua com o julgador de edição de cada projeto
  (configuração dele); nenhum gatilho por palavra no módulo.
- Confirmação ao vivo, num commit de verdade numa sessão nova,
  pendente -- ver [tasks.md](../docs/tasks.md).
