# 0070 — Gabaritos de commit e de PR declarados pelo projeto

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0070 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o projeto declara onde estão os gabaritos (modelos de
texto) da mensagem de commit e do corpo do PR e, se quiser, como
reconhecer as seções de cada um. Antes de commitar ou de abrir um PR, o
gabarito declarado precisa ter sido lido por inteiro na sessão; com
seções declaradas, o texto precisa ter cada uma delas. O módulo não
guarda gabarito nenhum nem caminho de arquivo nenhum: sem declaração,
nada é exigido.

## Status

Aceito. Substitui, de
[decisions/0066](<0066-projeto-chama-o-modulo-nada-copiado.md>), o
modelo de PR do módulo usado quando o projeto não tem o próprio; e, de
[decisions/0022](<0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>),
o caminho do modelo e o formato de título de seção fixos no código.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-modelo-de-pr-com-caminho-fixo-no-codigo>):
a checagem do corpo do PR tinha o caminho do modelo escrito no código,
procurava o arquivo na pasta de trabalho da tarefa (nunca na pasta
principal do repositório), usava um modelo guardado dentro do próprio
módulo quando o projeto não tinha o dele, e reconhecia seção por um
início de linha fixo. Num projeto que guarda o modelo só na pasta
principal, fora do controle de versão, a checagem nunca usava o modelo
do projeto. E nada levava o modelo de mensagem de commit do projeto até
a IA antes do commit: o formato só aparecia nas travas de padrão (peça
5), depois de a mensagem já escrita.

Alternativas reais:

- **Manter o caminho fixo, só passando a ler da pasta principal** --
  descartada: continua um caminho de arquivo escrito no código do
  módulo.
- **Manter o modelo do módulo como reserva** -- descartada: um
  gabarito dentro do módulo é formato de texto imposto a todo projeto
  sem declaração.
- **Configurar o modelo de commit do próprio git na instalação** --
  descartada: o git só usa esse modelo quando abre o editor de texto;
  mensagem passada direto no comando, como a IA faz, nunca passa por
  ele.
- **Mostrar o gabarito à IA no início da sessão** -- descartada: o que
  foi mostrado se perde quando a conversa é resumida, e nada confere
  que o gabarito estava presente na hora do commit ou do PR.
- **Peça nova de declaração: gabarito por momento, lido da pasta
  principal, com leitura exigida antes do momento e seções opcionais**
  -- escolhida.

## Decisão

- Peça 14, bloco `gabaritos` do arquivo de declaração:
  `gabarito: <momento> caminho=<arquivo> [secao=<expressão regular>]`.
  `momento` é vocabulário do mecanismo: `commit` (mensagem de commit)
  ou `pr` (corpo do PR). `caminho=` é relativo à pasta principal do
  repositório, ou absoluto. `secao=` reconhece, no gabarito, as linhas
  de título de seção.
- Antes de `git commit` e de `gh pr create`, com gabarito declarado pro
  momento: o arquivo precisa existir e ter leitura válida nesta sessão
  (vale até a conversa ser resumida) -- senão bloqueia, liberável por
  `AUTORIZO-TRAVA`. Com `secao=`, cada linha do gabarito que bate com
  ela precisa aparecer, literal, no texto: a mensagem (o texto do
  comando) no commit; o corpo (`--body` ou `--body-file`) no PR.
- Sem gabarito declarado pro momento, nada é exigido -- nem corpo de
  PR.
- O modelo de PR do repositório do módulo sai: o módulo não guarda
  gabarito nenhum.

## Consequências

- `ganchos/antes-da-acao.sh` (seção 3, commit; seção 3c, PR) passa a
  ler o gabarito pela declaração (`gabarito_caminho`,
  `gabarito_secoes`, `ganchos/lib/convencao.sh`); nenhum caminho nem
  formato de gabarito sobra no código.
- O comando que marca cada momento (`git commit`, `gh pr create`)
  continua reconhecido pelo mecanismo, como já era nas outras checagens
  desses dois momentos.
- Projeto que dependia do modelo do módulo, sem declarar o próprio,
  deixa de ter o corpo do PR conferido até declarar um gabarito.
- Teste num projeto de teste descartável, com declaração e entrada
  fabricadas, 13 casos, todos certos: PR e commit antes de ler o
  gabarito barram, e depois da leitura passam; corpo sem uma seção
  declarada barra; sem gabarito declarado, PR sem corpo e commit
  passam; gabarito declarado que não existe barra. De dentro de uma
  pasta de trabalho de tarefa, com o gabarito só na pasta principal e
  fora do controle de versão: a leitura do arquivo da pasta principal
  vale, e o corpo vindo de arquivo (`--body-file`) é conferido.
- Confirmação ao vivo, numa sessão real, pendente -- ver
  [tasks.md](../docs/tasks.md).
