# 0080 — O vigia do git julga o commit pelo comando do juiz que o projeto declara

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0080 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* as perguntas de julgamento do commit passam a valer pra
todo commit, feito pela IA ou não: o próprio git chama o juiz do módulo,
por um comando que o projeto declara. Quem reconhece o commit é o git, e
não mais o filtro de comando de uma ferramenta de IA.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-28-commit-feito-fora-da-ia-nunca-era-julgado>)
e
[findings.md](<../docs/findings.md#2026-12-28-juiz-do-commit-rodava-em-comando-que-nao-era-commit>):
o julgamento do momento commit só existia como verificador ligado na
ferramenta de IA; commit feito fora dela nunca era julgado. E esse
verificador dependia do filtro de comando da ferramenta, que deixa
passar comando que ela não consegue analisar
([pitfalls.md](<../docs/pitfalls.md#2026-08-28-filtro-if-falha-aberto-em-comando-nao-parseavel>),
[decisions/0011](<0011-auto-portao-contra-falha-aberta-do-filtro-if.md>)):
um laço de comandos chamou o juiz, que aprovou sem julgar.

Alternativas reais:

- **Julgar as mensagens na abertura do PR** -- descartada: commit feito
  e PR aberto fora da IA continuam sem julgamento.
- **Decidir no texto de cada comando se é commit** -- descartada: é o
  mesmo filtro que deixa passar.
- **O vigia `commit-msg` chama o juiz por um comando que o projeto
  declara** -- escolhida: só o git sabe, com certeza, que há um commit,
  e o módulo continua sem conhecer ferramenta.

## Decisão

- Peça 12 (bloco `chamada`) ganha `juiz: <comando>`: uma linha de shell
  que recebe na entrada padrão o texto de chamada do juiz, com os dados,
  e devolve na saída padrão a resposta final dele.
- O texto de chamada mora num lugar só (`juiz_chamada`,
  `lib/convencao.sh`); `scripts/consulta.sh chamada-do-juiz <momento>`
  o mostra, pra ligar o verificador da ferramenta nos outros momentos.
- `commit-msg`, depois dos padrões, com pergunta de julgamento do
  momento commit e `juiz:` declarados, e sem mesclagem em andamento:
  roda o comando na pasta de trabalho, com o ambiente que o git deu ao
  vigia (o juiz vê pelo `git diff --cached` o que vai mesmo pro commit),
  mais `CONFORMIDADE_PROJETO` e `CONFORMIDADE_ASSISTENTE=juiz`, e
  entrega os dados `{"origem": "vigia-do-git", "momento": "commit",
  "mensagem": ...}`.
- Aprovado: a última linha da resposta é `aprovado`, ou a resposta é a
  forma declarada em `saida: julgamento-aprovado`. Qualquer outra
  resposta barra, com o motivo. Comando que falta, que termina com erro
  ou que não responde barra (falha fechada); sem `jq`, também. Se a
  mensagem ou os arquivos do commit mudam enquanto o juiz julga, barra.
  Commit feito de dentro de um assistente do módulo barra.
- `CONFORMIDADE_ASSISTENTE=<nome>`, posta só pelo módulo, faz os
  ganchos tratarem quem age como esse assistente do módulo
  (`assistente_pela_variavel`, `lib/common.sh`): a ferramenta aberta pelo
  comando pode rodar os ganchos do projeto, e o juiz não é a sessão
  principal. Numa sessão de assistente do módulo, a mensagem que chega
  nunca é da pessoa: nenhuma frase vale ali.
- `assistentes/juiz.md` aceita os dados de origem `vigia-do-git` e
  mantém o "não sendo commit, aprove" pro verificador da ferramenta.

## Consequências

- Commit que não passa pelo `commit-msg` não é julgado: cherry-pick e
  revert sem conflito, `am`, `merge --ff-only`, os passos de rebase que
  não editam a mensagem, e `--no-verify` (decisão da pessoa; a IA é
  barrada). Mesclagem também não, pelo desenho.
- Commit feito à mão passa a esperar o juiz; limite de tempo, se o
  projeto quiser, vai no próprio comando.
- Projeto que ainda liga o verificador da ferramenta no momento commit
  julga o commit da IA duas vezes, e o verificador pode receber comando
  que não é commit.
- Na bateria do grupo, 1014 casos, com um comando-juiz inventado, 780 deles gerados; a versão anterior falhava em 651; das 38 versões quebradas de propósito, as 26 que chegaram ao fim foram pegas. Bateria final, rodada depois de juntar todos os itens, num projeto de teste descartável com uma ferramenta inventada: 251 casos (15 de reprodução, 59 de comportamento, 7 de controle, 156 gerados com o esperado calculado pela construção de cada caso e 14 iguais à versão anterior), todos certos; a versão anterior falha em 123, só nos casos dos itens. 39 de 39 versões do código quebradas de propósito foram pegas.
- Confirmação ao vivo num projeto hospedeiro pendente -- ver
  [tasks.md](../docs/tasks.md).
