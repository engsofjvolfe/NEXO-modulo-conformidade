# 0061 — Nenhuma regra de projeto no código do módulo

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0061 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* as regras que ainda estavam escritas direto no código do
módulo (proibir emoji, pedir confirmação antes de busca ampla, exigir
pasta de trabalho separada, frases de "antes e depois", forma do corpo
do commit, palavras que anunciam entrega, lembretes, comando antes de
remover pasta de trabalho, revisão antes de PR, investigação antes de
reescrever histórico, citar documento só depois de ler) passam a ser
declaradas pelo projeto. O módulo só oferece o mecanismo. Nenhuma
proteção sai: o projeto de origem declara cada uma e continua com
todas.

## Status

Aceito.

## Contexto

O princípio do módulo já era "zero opinião de projeto no código"
([concept.md](../docs/concept.md), Escopo), mas várias regras de um
projeto específico continuavam fixas: a lista de comandos de busca
tratados como busca ampla; o banimento de emoji (visto como "fato sem
parâmetro"); o caminho `/.claude/worktrees/` como exigência; frases em
português de "antes e depois"; a forma "lista de itens, com fecho
'Testado'" do corpo do commit; as palavras "pronto", "concluído",
"finalizado"; os títulos do modelo de PR; nomes de artefato
(`concept`, `architecture`) e de pasta (`modulos/`, `_template`) na
checagem antes do teste isolado; `./gradlew --stop` antes de remover
worktree; o texto dos lembretes pós-compactação e pós-merge; a frase
antiga de branch protegida; a exigência de `/revisar-pr` antes de PR;
a exigência de investigar antes de reescrever histórico; a regra de
citação (retirada por [decisions/0040](<0040-motor-de-artefatos-com-template-de-caminho-e-dependencia.md>)
por vazar entre módulos, mas ainda ativa no projeto de origem); e as
permissões de ferramenta no modelo de configuração.

Alternativas reais:

- **Deixar como padrão do módulo, desligável pelo projeto** --
  descartada: continua sendo regra de um projeto escrita no módulo;
  outro projeto herdaria uma regra que nunca escolheu.
- **Tirar as regras sem oferecer mecanismo** -- descartada: o projeto
  de origem perderia proteção que já tinha.
- **Mecanismo genérico no módulo, regra declarada pelo projeto** --
  escolhida.

## Decisão

Vocabulário novo, todo opcional (sem declaração, nada aciona):

- Peça 2 (artefatos): linha `escopo-ignorado: <nome>[,<nome>]` --
  escopo que nunca casa artefato nenhum; campo `fluxo=sim` --
  ler o artefato pergunta se precisa escrever ali; artefato de comando
  com `depende-de=` -- antes de rodar o comando, cada escopo com
  arquivo alterado precisa ter um desses artefatos tocado.
- Peça 5 (padrões): superfícies `comando`, `resposta`,
  `edicao-nao-versionado`, `commit-diff-novo`, `commit-titulo`,
  `commit-corpo-linha`; campos `acao=perguntar`, `motivo=`, `ate=`,
  `ignorar-maiusculas=sim`; valores especiais `@emoji` e
  `@git-status-limpo`; tipos `citacao-exige-leitura` e
  `exige-companheiro`.
- Peça 8 (branches): linhas `frase-sobrescrever:`,
  `pr-exige-revisao: sim`, `reescrita-exige-investigacao: regex=`.
  A investigação é conferida no registro de comandos da sessão, nunca
  na conversa.
- Peça 10 (nova, bloco `worktree`): `worktree: obrigatoria caminho=`
  e `worktree: antes-de-remover se-existir= comando=`.
- Peça 11 (nova, bloco `lembretes`): `lembrete: compactacao texto=` e
  `lembrete: pos-merge texto=`.
- Títulos exigidos no corpo do PR lidos do modelo de PR do próprio
  projeto (`.github/pull_request_template.md`, convenção do GitHub).
- `stop_emoji_check.sh` vira `stop_padroes_resposta.sh`, que aplica
  todo padrão declarado com `superficie=resposta`.
- Modelo de configuração do módulo (`.claude/settings.json`) sem
  permissões nem ganchos de julgamento -- os dois são configuração do
  projeto.

## Consequências

- O projeto de origem declara, na própria lista local, cada regra que
  antes estava fixa -- mesmo comportamento, conferido pelo teste
  isolado de [decisions/0060](<0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>)
  (os 48 casos usam essa mesma lista).
- `antes-de-remover` passa a rodar de verdade no projeto de origem: o
  caminho fixo antigo (`gradlew` na raiz da worktree) nunca existia
  nele.
- A barreira de busca declarada aproxima a anterior por expressão
  regular; o caso "`ls` com vários caminhos" vira "quatro ou mais
  argumentos".
- [decisions/0048](<0048-antes-e-depois-fica-fora-desta-rodada.md>)
  fica substituída por esta.
