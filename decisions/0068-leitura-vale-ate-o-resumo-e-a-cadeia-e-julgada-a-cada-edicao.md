# 0068 — Leitura vale até o resumo da conversa; a cadeia é julgada a cada edição

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0068 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* a garantia de que o que a IA escreve num documento está de
acordo com os documentos de que ele depende não fica a cargo da memória
dela. A cada edição, um agente confere o texto novo contra a cadeia do
fluxo daquele documento. A cadeia é dada de forma mecânica, pela
declaração do projeto, e o agente lê só as partes pertinentes, no
espaço dele, sem gastar o contexto da IA que trabalha. Uma leitura
completa vale até a conversa ser resumida; nada mede nem lê a
conversa.

## Status

Aceito. Substitui
[decisions/0023](<0023-frescor-por-tokens-estimados-substitui-janela-por-numero-de-acoes.md>).

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-frescor-por-tamanho-do-arquivo-da-conversa-expira-cedo-demais>):
a validade de uma leitura era medida pelo crescimento do arquivo da
conversa, que cresce bem mais rápido que o contexto real -- a leitura
vencia depois de poucos passos. O problema por trás tem quatro partes:
a IA pode perder ou distorcer o que leu, mesmo com o documento intacto
e logo depois da leitura; reler tudo a cada passo gasta contexto sem
necessidade; o que ela escreve precisa estar de acordo com os
documentos de que ele depende, conforme o fluxo de cada projeto; e a
checagem precisa ser objetiva, sem ler a conversa e sem o módulo
escolher o que é importante.

Pesquisa partindo desse problema: edição de documentos com
dependências confere cada mudança contra os documentos ligados e
recupera só as partes relacionadas, em vez de reenviar o documento
inteiro
([LEDGER](https://arxiv.org/pdf/2606.28379)); verificação externa das
dependências entre agentes
([SagaLLM](https://www.vldb.org/pvldb/vol18/p4874-chang.pdf));
conferência de consistência ao longo da produção
([SEQCV](https://proceedings.neurips.cc/paper_files/paper/2025/file/19206a6ed5ed0aaeed440448dfc5cf7e-Paper-Conference.pdf));
trecho em vez de arquivo inteiro pra reduzir contexto
([Stale Context in AI Coding](https://vexp.dev/blog/stale-context-ai-coding-problem)).

Alternativas reais:

- **Tamanho da conversa** -- descartada: depende da conversa e vence
  cedo demais.
- **Número de ações ou tempo de relógio** -- descartada: número
  escolhido pelo módulo, sem relação com o que a IA perde.
- **Leitura vale enquanto o arquivo não mudar ("ligação suspeita")** --
  descartada: deixa de fora a IA, que pode perder o que leu com o
  arquivo intacto.
- **Reler toda a cadeia a cada passo do fluxo** -- descartada: gasta
  contexto da IA que trabalha a cada passo.
- **Conferir o resultado: a cada edição, um agente julga o texto novo
  contra a cadeia dada pela declaração do projeto; a leitura da sessão
  vale até a conversa ser resumida** -- escolhida.

## Decisão

- `lib/convencao.sh`: `artefato_cadeia` -- todo artefato de que o
  artefato do arquivo depende, direta ou indiretamente (`depende-de=` e
  `depende-de-escrita=`), no mesmo escopo, só pela declaração.
  Catálogo (`/**`) lista cada arquivo existente nele.
- `scripts/cadeia.sh <arquivo>`: imprime essa cadeia com caminho
  absoluto -- o comando que o julgamento de edição de cada projeto
  chama. `antes-da-acao.sh`, seção 1, deixa um assistente rodar
  esse comando (e só ele) antes da leitura obrigatória
  ([decisions/0067](<0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>)).
- `lib/common.sh`: `leitura_registrar`, `leitura_valida`,
  `leitura_valida_com_sufixo`, `leituras_invalidar` no lugar da medida
  por tamanho da conversa. Toda checagem de leitura (leitura
  obrigatória, leitura parcial, reler antes de editar, citação,
  `depende-de=`) usa essa validade.
  `conversa-resumida.sh` apaga todas as leituras da sessão
  quando a conversa é resumida.
- O julgamento em si é do juiz do módulo (`assistentes/juiz.md`),
  contra as perguntas que o projeto declara (peça 13,
  [decisions/0066](<0066-projeto-chama-o-modulo-nada-copiado.md>)); o
  projeto só o chama, e libera na própria ferramenta o comando da
  cadeia.

## Consequências

- Teste da cadeia, projeto de teste com a declaração de artefatos de
  um projeto real: arquitetura lista o conceito; esquema, código e
  decisão listam arquitetura e conceito; pendências, molde e arquivo
  fora do fluxo não listam nada. No próprio projeto real, a
  arquitetura de um módulo lista o conceito dele.
- Teste pelo despachante inteiro: editar sem leitura barra; com a
  leitura do próprio arquivo e do documento de que ele depende passa;
  depois do resumo da conversa barra até ler de novo.
- Teste do comando pelo julgador, com leitura obrigatória declarada: a
  sessão principal continua barrada antes da leitura; o assistente
  roda o comando e lê documento da cadeia; o comando junto com outro
  barra.
- Confirmação ao vivo do julgamento usando a cadeia numa sessão real,
  pendente -- ver [tasks.md](../docs/tasks.md).
