# 0063 — Entrega no PR: etiqueta e pasta limpa

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0063 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* a entrega de uma tarefa acontece no momento em que o PR
é aberto, e esse momento é reconhecido pelo próprio comando que abre
o PR, nunca por palavra da resposta da IA. Nesse momento valem duas
exigências: a pasta da tarefa precisa estar limpa (senão o PR nem
abre), e a resposta em que o PR é aberto precisa trazer a etiqueta de
entrega declarada pelo projeto. Se a etiqueta for esquecida, a
resposta é barrada ali mesmo, e só ali.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-entrega-com-repositorio-limpo-disparava-por-palavra-comum>):
a exigência de repositório limpo na entrega era reconhecida por
palavras comuns na resposta final (`pronto|conclu[ií]d|finalizad`, em
qualquer ponto do texto). Disparou numa resposta que só usava "pronto"
no sentido de "já preparado", cobrando arquivos soltos que já existiam
na pasta principal antes da sessão. A lista nasceu no código do módulo
e passou, sem mudança, pra declaração do projeto que usava o módulo
([decisions/0061](<0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>));
os comentários do módulo apresentavam "palavras de entrega" como
exemplo de uso. Na superfície `comando`, `CONVENCAO_CWD` nunca era
definido, e `@git-status-limpo` olhava a pasta do processo do gancho.

Alternativas reais:

- **Lista de palavras mais estreita** -- descartada: continua sendo
  palavra de linguagem comum, sem garantia de sentido.
- **Etiqueta escrita pela IA, sem nada que reconheça o momento** --
  descartada: depende de quem é fiscalizado lembrar de escrever; o
  esquecimento passaria sem checagem.
- **Só a pasta limpa no comando de abrir PR, sem etiqueta** --
  descartada: a entrega fica sem declaração explícita na própria
  resposta, visível pra quem conduz o trabalho.
- **Foto do estado da pasta no começo da sessão, cobrando só o que
  apareceu depois** -- descartada: com a checagem no comando de abrir
  PR, rodado na pasta própria da tarefa (que nasce limpa), arquivo
  solto antigo da pasta principal nunca entra na conta; a foto só
  enfraqueceria a checagem dentro da pasta da tarefa.
- **O comando de abrir PR marca o momento; nele, pasta limpa e
  etiqueta na resposta** -- escolhida.

## Decisão

- Peça 5 ganha `tipo=exigido-apos-comando` (`lib/convencao.sh`):
  depois que um comando que bate com `gatilho=` roda sem erro,
  `depois-da-acao.sh` grava uma marca na pasta da sessão; no fim
  da resposta, `fim-da-resposta-padroes.sh` exige que o texto bata com
  `valor=` e só então apaga a marca. Sem a etiqueta, a resposta é
  barrada (`AUTORIZO-TRAVA` libera, salvo `absoluto=sim`).
- `antes-da-acao.sh`, seção dos padrões de comando: `CONVENCAO_CWD` passa a ser a
  pasta informada ao gancho, pra `@git-status-limpo` conferir a pasta
  onde o comando roda.
- Comentários de `fim-da-resposta-padroes.sh` e `fim-da-resposta-fatos.sh` e a
  referência de `COMO-USAR.md` não apresentam palavra da resposta como
  gatilho de entrega. Forma de declarar, no arquivo de instruções do
  projeto hospedeiro (a etiqueta é escolha de cada projeto):

  ```
  padrao: entrega-com-repositorio-limpo tipo=exigido-se gatilho="(^|[;&|(])[[:space:]]*gh[[:space:]]+pr[[:space:]]+create\b" valor=@git-status-limpo superficie=comando motivo="..."
  padrao: entrega-com-etiqueta tipo=exigido-apos-comando gatilho="(^|[;&|(])[[:space:]]*gh[[:space:]]+pr[[:space:]]+create\b" valor="<etiqueta>" superficie=resposta motivo="..."
  ```

## Consequências

- Teste pelo despachante inteiro, projeto de teste com a primeira
  declaração: arquivo fora do commit barra `gh pr create` (inclusive
  depois de `cd . &&`); pasta limpa libera; `echo "gh pr create"` não
  dispara.
- Teste dos dois ganchos (depois do comando e fim da resposta), com a
  segunda declaração, sete casos certos: resposta comum, comando
  qualquer, texto citando o comando e PR que falhou ao abrir não pedem
  etiqueta; PR aberto com resposta sem a etiqueta barra; a mesma
  resposta com a etiqueta passa; a resposta seguinte não pede de novo.
- A pasta conferida é a que a ferramenta de IA informa ao gancho -- ela
  não acompanha um `cd` escrito dentro do próprio comando (ver
  [pitfalls.md](<../docs/pitfalls.md#2026-09-10-cwd-do-gancho-nao-acompanha-cd-dentro-do-proprio-comando>)).
  Abrir o PR com `cd <pasta da tarefa> && gh pr create` a partir da
  pasta principal confere a pasta principal.
- Confirmação ao vivo, numa sessão nova, pendente -- ver
  [tasks.md](../docs/tasks.md).
