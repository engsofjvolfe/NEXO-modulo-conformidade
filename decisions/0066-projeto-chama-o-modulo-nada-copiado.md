# 0066 — O projeto chama o módulo, nada copiado

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0066 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o projeto que usa este módulo chama o módulo na pasta
dele; nada do módulo é copiado pra dentro do projeto, e nada do
projeto vai pra dentro do módulo. Do lado do projeto fica só
configuração. Os assistentes de revisão e o comando `/revisar-pr` são
carregados direto da pasta do módulo, por um mecanismo oficial do
Claude Code. O `.claude/settings.json` do módulo é só a configuração do
repositório do módulo, inclusive o julgamento de commit dele, e nunca
vai pros projetos.

## Status

Aceito. Substitui
[decisions/0034](<0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>)
e
[decisions/0038](<0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>).

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-copias-do-modulo-dentro-do-projeto-de-origem-e-revisores-ausentes>):
o instalador copiava ganchos, assistentes, comando de revisão,
`settings.json`, modelo de PR, estilo de prosa e scripts pra dentro do
projeto, e um gancho de início de sessão sincronizava essas cópias. No
projeto de origem, que chama os ganchos direto da pasta do módulo,
sobravam seis cópias, uma delas desatualizada; os assistentes de
revisão e o `/revisar-pr` não existiam ali, embora abrir PR exigisse a
revisão. O `.claude/settings.json` do módulo servia ao mesmo tempo de
modelo copiado e de configuração do próprio repositório do módulo --
o julgamento de commit do repositório do módulo não tinha onde morar
sem ir junto pros projetos.

Alternativas reais:

- **Continuar copiando, com sincronização a cada sessão** --
  descartada: a cópia desatualiza, duplica o módulo dentro de cada
  projeto e mistura o que é de cada um.
- **Distribuir os assistentes e o comando como plugin do Claude Code**
  -- descartada: amarra o módulo a um mecanismo de distribuição
  próprio da ferramenta de IA; deixa de ser agnóstico.
- **Guardar a configuração do repositório do módulo numa pasta
  separada, ou num arquivo só desta máquina, fora do git do módulo** --
  descartada: parte do módulo fora do módulo.
- **O projeto chama o módulo na pasta dele, e só escreve a própria
  configuração** -- escolhida.

## Decisão

- `scripts/instalar.sh` não copia nada. Escreve só a configuração do
  projeto: o marcador `.claude/conformidade-caminho`; o
  `.claude/settings.json` do projeto (só quando ele ainda não existe),
  montado por `settings_do_projeto` (`lib/common.sh`) a partir do
  `settings.json` do módulo, com cada gancho chamado direto da pasta do
  módulo e sem nenhum gancho tipo `agent`; a pasta do módulo em
  `permissions.additionalDirectories` no `.claude/settings.local.json`
  do projeto, que faz o Claude Code (v2.1.349 ou mais novo) carregar
  dali assistentes, comandos e skills; e o `core.hooksPath` do git
  apontando pra `scripts/hooks` do módulo. `scripts/instalar-hooks.sh`
  aponta pra mesma pasta do módulo.
- `session_start_sync_modulo.sh` sai: não existe cópia a sincronizar.
- A checagem do corpo do PR (`dispatch_pretooluse.sh`, seção 3c) usa
  o modelo do próprio projeto e, sem ele, o modelo do módulo, lido da
  pasta dele.
- O `.claude/settings.json` do módulo leva o julgamento de commit do
  repositório do módulo (gancho tipo `agent`, preso a `git commit`) --
  configuração dele, nunca levada pros projetos. A regra própria de
  narração no commit deixa de ser lista de palavras
  (`.claude/regras-proprias.md`).

## Consequências

- Teste do instalador num projeto de teste, com o módulo fora dele,
  rodado duas vezes: só a configuração foi escrita (marcador,
  `settings.json`, `settings.local.json`, `core.hooksPath`); cada
  gancho do `settings.json` gerado aponta pra um arquivo que existe na
  pasta do módulo; nenhum gancho de julgamento; a segunda execução não
  muda nada.
- Teste da checagem do corpo do PR num projeto sem modelo próprio:
  corpo fora do modelo do módulo barra; corpo com todas as seções
  passa.
- No projeto de origem: as seis cópias apagadas, sem nenhuma mudança
  no estado do git dele; a pasta do módulo listada no
  `settings.local.json` dele.
- Falta, uma vez em cada máquina, aceitar a confiança na pasta do
  módulo e na do projeto (exigência do Claude Code pra carregar
  assistentes de uma pasta listada). Confirmação ao vivo de que os
  assistentes e o `/revisar-pr` aparecem, pendente -- ver
  [tasks.md](../docs/tasks.md).
