# 0082 — Caminho vale pelo lugar que indica, a partir da pasta de trabalho

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0082 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* um caminho de arquivo passa a valer pelo lugar que ele
indica no projeto, não pela forma como foi escrito nem pela pasta onde a
conversa está: as regras de documento valem igual com a conversa numa
subpasta; a ferramenta interna do projeto vale só pra ela mesma; todo
destino de redirecionamento é conferido; um nome partido por aspas é
lido junto; e nome de arquivo com espaço ou acento entra inteiro na
conferência do commit.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-31-pasta-atual-numa-subpasta-desligava-as-regras-de-documento>),
[findings.md](<../docs/findings.md#2026-12-31-ferramenta-interna-valia-por-pedaco-de-texto>),
[findings.md](<../docs/findings.md#2026-12-31-caminho-protegido-escapava-no-segundo-redirecionamento-e-partido-por-aspas>)
e
[findings.md](<../docs/findings.md#2026-12-31-nome-com-espaco-ou-acento-escapava-da-conferencia-do-commit>):
o caminho relativo dos modelos de documento era calculado a partir da
pasta atual; a ferramenta interna do `.gitignore` valia por pedaço de
texto em qualquer lugar do caminho ou do comando; só o primeiro destino
de redirecionamento era conferido; e a lista de arquivos do commit era
partida em espaços, com o nome acentuado entre aspas.

Alternativas reais:

- **Pasta atual como raiz dos modelos, pedindo que a sessão nunca saia
  da raiz** -- descartada: a pasta atual muda com um `cd`, e nada barra
  isso.
- **Raiz da pasta de trabalho onde o arquivo fica** (a principal ou uma
  worktree, `pasta_de_trabalho_de`), com `.` e `..` resolvidos --
  escolhida; é a mesma raiz que a pasta de tarefa já usa
  ([decisions/0079](<0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>)).
- Pra ferramenta interna no terminal: **isentar quando o caminho aparece
  em qualquer ponto do comando** (como era) -- descartada: um comentário
  ou um caminho que só passa pela pasta isentava o comando inteiro;
  **isentar quando toda palavra que indica caminho fica dentro dela** --
  escolhida.

## Decisão

- `caminho_relativo_a_pasta_de_trabalho` (`lib/common.sh`): o caminho de
  um arquivo relativo à raiz da pasta de trabalho onde ele fica. Usado
  antes da ação (`antes-da-acao.sh`, seção 2) e depois dela
  (`depois-da-acao.sh`, registro de edição e de leitura).
- `is_internal_tooling_path`: o caminho, com `.` e `..` resolvidos, fica
  em `<raiz>/<item da lista>` ou dentro dele -- nunca numa pasta de mesmo
  nome mais funda. `command_touches_internal_tooling`: cada pedaço do
  comando só cita caminhos da ferramenta interna (palavra com `/` ou que
  existe a partir da pasta atual), e ao menos um.
- `pedaco_analisar`: `#` no começo de uma palavra, fora de aspas, é
  comentário do shell até o fim do pedaço.
- Seção 0p: todo destino de redirecionamento de cada pedaço é conferido
  (`PEDACO_REDIR_ARQUIVOS`); `texto_cita_protegido` também procura no
  texto sem aspas e sem barra invertida, como o shell junta o nome.
- Seção 3 e `lib/convencao.sh` (contagem do portão, pendência
  resolvida): a lista de arquivos do commit vem separada por NUL
  (`git diff --cached --name-only -z`), cada nome inteiro.

## Consequências

- Com a lista de terminal declarada (peça 15), um comando com comentário
  no fim passa a bater com a forma do programa (`git status # x` com
  `permitido: git status`).
- O que vale pelo lugar do arquivo (caminho relativo à pasta de
  trabalho, ferramenta interna, nomes do commit) não depende da forma da
  ação. O destino de redirecionamento e o nome partido por aspas são
  leitura do texto, antes da ação; caminho protegido mudado de outra forma
  (nome montado por um código, numa variável, relativo a uma pasta trocada
  por `cd`) é visto depois, pelo efeito
  ([decisions/0090](<0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)).
- Testado num projeto de teste descartável, com uma ferramenta inventada:
  942 casos, com o esperado calculado pela construção de cada caso
  (comandos, caminhos, nomes de arquivo, respostas do juiz e ações que
  mudam regra, branch ou commit por formas que o texto não mostra -- numa
  ação que falha, em segundo plano --, gerados por combinação) e casos de
  controle, todos certos; a versão anterior falha em 463 -- 462 nos casos
  dos itens e um de controle, um bloqueio falso dela (`git branch -f
  <outra>` rodado na branch protegida). 600 ações comuns sorteadas, em duas
  sequências, com os vigias do git ligados (348 passaram, 252 barradas),
  deram o mesmo resultado da versão anterior. 50 versões do código
  quebradas de propósito, todas pegas.
- Confirmação ao vivo numa sessão real pendente -- ver
  [tasks.md](../docs/tasks.md).
