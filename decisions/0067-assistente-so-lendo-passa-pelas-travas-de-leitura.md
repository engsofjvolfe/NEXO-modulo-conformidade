# 0067 — Assistente só lendo passa pelas travas de leitura

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0067 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* quando quem chama a ferramenta é um assistente
(chamado pela IA principal, ou um verificador de julgamento), e não a sessão
principal, a leitura obrigatória, a leitura parcial e a pergunta de
etapa do fluxo deixam ele ler à vontade -- ler não muda nada. Tudo que
muda arquivo, e todo comando, continua passando pelas mesmas travas. A
leitura feita por um assistente nunca conta como leitura da sessão
principal. Como o verificador só pode rodar comando já liberado, cada
projeto libera, na própria configuração, os comandos de leitura do git
que os julgadores dele usam.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo>):
os verificadores de julgamento não conseguiam abrir arquivo nem rodar
comando, porque as travas do módulo tratavam cada um como uma sessão
que ainda não tinha lido nada. Pela documentação da ferramenta de IA
em uso: quando um assistente age, os ganchos disparam como na conversa
principal, e a entrada traz a identificação do assistente; o
verificador de julgamento é um assistente, e só roda comando já
liberado -- o que precisaria de aprovação é negado.

Alternativas reais:

- **Liberar só o verificador de julgamento, separado de qualquer outro
  assistente** -- descartada: a entrada não traz dado que separe os
  dois; e o que se libera é só ler.
- **Liberar toda chamada vinda de assistente** -- descartada: um
  assistente que escreve ou roda comando ficaria sem trava.
- **Fazer o verificador herdar as leituras da sessão principal** --
  descartada: não há ligação documentada entre os dois; e a leitura do
  assistente passaria a contar como da sessão principal.
- **Assistente só lendo passa; a leitura dele nunca conta pra sessão
  principal; cada projeto libera os comandos de leitura do git dos
  próprios julgadores** -- escolhida.

## Decisão

- Dado `assistente` da entrada (peça 12, `chamada`: o projeto declara
  onde a ferramenta dele traz a identificação de quem age, quando é um
  assistente).
- `antes-da-acao.sh`, seção 1: chamada com o dado `assistente` e ação
  do tipo `ler` ou `buscar` passa direto -- sem leitura obrigatória,
  sem frescor de leitura parcial, sem a pergunta de `fluxo=sim`.
  Comando `git` já passava pela leitura obrigatória; os comandos de
  consulta do módulo (`scripts/cadeia.sh`, `scripts/consulta.sh`)
  também passam; qualquer outro comando, e toda edição, seguem
  barrados como antes.
- `depois-da-acao.sh`, seção 2: leitura com o dado `assistente` não é
  registrada na síntese da sessão.
- Permissão é sempre configuração de cada projeto: cada um libera, pros
  próprios julgadores, os comandos de leitura do git que eles usam
  (`git merge-base`, `git diff`, `git cat-file`, `git log`,
  `git show`). Os julgadores rodam um comando
  git por vez, sem comando dentro de comando.

## Consequências

- Teste pelo despachante inteiro, projeto de teste com leitura
  obrigatória e artefato `fluxo=sim`, mesma sessão pra sessão
  principal e assistente (o pior caso), nove casos certos: a sessão
  principal continua barrada antes da leitura obrigatória; o
  assistente lê outro arquivo, um documento de etapa do fluxo e um
  trecho de arquivo, e consulta o git; o assistente continua barrado
  pra outro comando e pra escrever; a leitura do assistente não libera
  a sessão principal; a leitura da própria sessão principal libera.
- Confirmação ao vivo pendente: o verificador de julgamento trazendo a
  identificação de assistente nas próprias chamadas (documentado pra
  assistentes, sem mostrar o caso do verificador) -- ver
  [tasks.md](../docs/tasks.md).
