# 0075 — Regras protegidas e conferências do git

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0075 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* a IA não mexe nas próprias regras -- a pasta do módulo, o
arquivo de regras do projeto, a configuração e os vigias do git, e os
caminhos que o projeto declarar --, nem pula ou desliga as conferências
do git. Só a pessoa decide. E a lista de comandos permitidos no terminal
(peça 15) passa a cobrir laços e condições do shell, aceita curinga no
caminho do programa e só barra escrita por redirecionamento dentro do
projeto.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-28-ia-podia-pular-ou-desligar-as-conferencias-do-git>)
e
[findings.md](<../docs/findings.md#2026-12-28-ia-podia-mexer-nas-proprias-regras>):
`git commit --no-verify` pulava os vigias do git, e a própria mensagem
do vigia de versão sugeria isso; a configuração que liga os vigias podia
ser trocada; e nada impedia a IA de editar o arquivo de regras do
projeto, o arquivo que liga os ganchos na ferramenta de IA ou a pasta do
módulo.

Alternativas reais:

- **Proteger só o que o projeto declarar** -- descartada como solução
  única: a pasta do módulo, o arquivo de regras e a ligação do módulo no
  git são do próprio módulo, iguais pra todo projeto.
- **Proteger também por leitura** -- descartada: ler não muda nada, e as
  travas de leitura (lista obrigatória, ler antes de editar) precisam
  dela.
- **Módulo protege o que é dele, o projeto declara o resto, e ler pela
  ação de leitura continua valendo** -- escolhida.

## Decisão

- Caminhos protegidos (`caminhos_protegidos`, `lib/common.sh`): a pasta
  do módulo (salvo quando o módulo é o projeto, ou um fica dentro do
  outro), o arquivo de declaração do projeto, a configuração e os vigias
  do git do projeto, e os declarados pela peça 16 (`protegido:
  <caminho>`, absoluto, com `~` ou relativo à pasta principal; arquivo
  ou pasta).
- `ganchos/antes-da-acao.sh`, seção 0p, pra sessão principal e
  assistente do projeto (assistente do módulo segue a própria lista):
  - escrever ou editar caminho protegido é barrado;
  - comando de terminal que cita caminho protegido é barrado -- em
    palavra (absoluta, relativa, com `~`, `./`, `../`), em destino de
    redirecionamento, ou escrito dentro de outra palavra (código entre
    aspas), nas formas absoluta, relativa ao projeto, `~/` e `$HOME/`.
    Script de consulta do módulo como programa continua valendo;
  - pular ou desligar as conferências do git é barrado: `--no-verify`
    (e `-n` no commit), `core.hooksPath` ou `conformidade.*` em `git
    config` ou em linha (`-c`), configuração do git por variável de
    ambiente (`GIT_CONFIG_*`).

  Tudo isso só a pessoa resolve: deixa a marca de bloqueio sem resposta
  ([decisions/0074](<0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)).
- O vigia de versão (`scripts/hooks/pre-commit`) deixa de sugerir pular
  o commit: quem decide é a pessoa.
- Peça 15: palavras reservadas do shell (`if`, `then`, `do`, `for`,
  `done`, `fi` e parecidas) não são programa; palavra da forma com `*`
  ou `?` é curinga (`*/gradlew <resto>`); escrita por redirecionamento
  só é barrada quando o destino fica dentro do projeto.

## Consequências

- Operação sobre uma pasta que contém um caminho protegido (mover a
  pasta inteira, por exemplo) não é reconhecida pela seção 0p; com a
  peça 15 declarada, o programa precisa estar na lista.
- Testado num projeto de teste descartável, com uma ferramenta
  inventada, 422 casos:
  - escrever e editar cada tipo de caminho protegido, pela sessão
    principal e por assistente do projeto, barra e para o trabalho;
  - ler continua igual ao controle;
  - caminhos de controle iguais à versão anterior;
  - terminal citando cada caminho protegido de cada forma, em vários
    comandos, barra;
  - 16 jeitos de pular ou desligar as conferências barram, e 8 comandos
    de git comuns ficam iguais à versão anterior;
  - módulo dentro do projeto continua editável, e o arquivo de regras
    não;
  - 120 laços e condições gerados contra a lista, com esperado pela
    construção;
  - escrita fora do projeto passa, e dentro barra.

  Nove versões do código quebradas de propósito foram pegas.
- Confirmação ao vivo numa sessão real pendente -- ver
  [tasks.md](../docs/tasks.md).
