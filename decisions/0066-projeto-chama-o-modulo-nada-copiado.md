# 0066 — O projeto chama o módulo, nada copiado

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0066 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o projeto que usa este módulo chama o módulo na pasta
dele; nada do módulo é copiado pra dentro do projeto, e nada do
projeto vai pra dentro do módulo. O módulo não conhece ferramenta de
IA nenhuma: tem interface própria (um gancho por momento do trabalho,
entrada lida e saída embrulhada pelo que o projeto declara), e todo
gancho é dele, inclusive o juiz das perguntas de julgamento. Qualquer
projeto, com qualquer ferramenta de IA, só declara as próprias regras
e chama o módulo.

## Status

Aceito. Substitui
[decisions/0034](<0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>),
[decisions/0038](<0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>)
e
[decisions/0058](<0058-isolamento-do-formato-de-entrada-da-ferramenta-hospedeira.md>);
substitui, de
[decisions/0060](<0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>)
e
[decisions/0061](<0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>),
o julgamento como configuração escrita pelo projeto;
substitui o marcador de
[decisions/0036](<0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>)
e o de
[decisions/0039](<0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>);
substitui os atalhos em cada worktree de
[decisions/0021](<0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>),
[decisions/0029](<0029-caminho-de-worktree-a-ligar-reaproveita-ferramenta-interna.md>)
e
[decisions/0032](<0032-worktree-nova-liga-pastas-locais-por-atalho.md>).

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-copias-do-modulo-dentro-do-projeto-de-origem-e-revisores-ausentes>):
o instalador copiava ganchos, assistentes, comando de revisão,
configuração da ferramenta de IA, modelo de PR, estilo de prosa e
scripts pra dentro do projeto, e um gancho de início de sessão
sincronizava essas cópias. Num projeto que chama os ganchos direto da
pasta do módulo, sobravam seis cópias, uma delas desatualizada; os assistentes de
revisão e o comando de revisão não existiam ali, embora abrir PR
exigisse a revisão.

Além das cópias, o módulo inteiro tinha a forma de uma ferramenta de
IA só: pastas no lugar que essa ferramenta lê, scripts com nome de
evento dela, entrada lida no formato dela (ainda que por tradutores
num arquivo só, decisions/0058), saída no formato dela, assistentes no
formato de agente dela, marcadores gravados na pasta de configuração
dela dentro do projeto, e uma configuração dela no próprio repositório
do módulo. Outra ferramenta de IA não tinha como usar os ganchos sem
mudar o módulo. O projeto escrevia, na configuração da ferramenta
dele, ganchos inteiros: os verificadores de julgamento, com as
perguntas e o procedimento, e o bloqueio de uma ação da ferramenta.

E o módulo procurava a declaração e o estado na pasta onde a IA
trabalhava. Numa pasta de trabalho de tarefa (worktree), isso exigia
um atalho ou uma cópia de cada arquivo local; num disco em que o
atalho é criado mas não abre, sobrava copiar as regras pra cada
worktree, e as cópias divergem.

Alternativas reais:

- **Continuar copiando, com sincronização a cada sessão** --
  descartada: a cópia desatualiza, duplica o módulo dentro de cada
  projeto e mistura o que é de cada um.
- **Distribuir os assistentes e o comando como extensão de uma
  ferramenta de IA** -- descartada: amarra o módulo a um mecanismo de
  distribuição próprio de uma ferramenta.
- **Manter a forma de uma ferramenta e isolar o formato dela em
  tradutores dentro do módulo** -- descartada: o módulo continua
  conhecendo uma ferramenta, e outra exigiria mudar o módulo.
- **O instalador montar a configuração da ferramenta de IA do
  projeto** -- descartada: o módulo passaria a conhecer uma ferramenta
  de IA; quem configura a ferramenta é o projeto.
- **Julgamento escrito pelo projeto, na configuração da ferramenta
  dele** -- descartada: o projeto passa a carregar gancho próprio, em
  vez de só usar o módulo.
- **Atalho ou cópia dos arquivos locais em cada worktree** --
  descartada: depende do disco aceitar atalho, e a cópia diverge.
- **Interface própria do módulo; todo gancho, inclusive o juiz, no
  módulo; o projeto declara as regras, num lugar só, e como a
  ferramenta dele entrega cada dado e recebe cada aviso, e só chama o
  módulo** -- escolhida.

## Decisão

- Nada do módulo fica numa pasta de ferramenta de IA. `ganchos/`: um
  script por momento do trabalho, com o nome do momento
  (`antes-da-acao.sh`, `depois-da-acao.sh`, `mensagem-da-pessoa.sh`,
  `inicio-da-sessao.sh`, `conferir-leitura-obrigatoria.sh`,
  `conversa-resumida.sh`, `fim-da-resposta-fatos.sh`,
  `fim-da-resposta-padroes.sh`, `fim-da-sessao.sh`,
  `criar-pasta-de-tarefa.sh`, `depois-de-entrar-na-pasta-de-tarefa.sh`,
  `remover-pasta-de-tarefa.sh`, `linha-de-status.sh`) e a biblioteca
  em `ganchos/lib/`. `assistentes/`: instruções em texto puro (o
  juiz, os quatro revisores, o fiscal de meio de tarefa e o
  procedimento de revisão de PR).
- O arquivo do projeto que configura a ferramenta de IA dele só
  chama: liga cada momento ao gancho, com a variável
  `CONFORMIDADE_PROJETO` (qualquer pasta do projeto); liga o verificador de IA da
  ferramenta, nos momentos de edição, commit e resposta, ao juiz
  (`assistentes/juiz.md`); registra os assistentes apontando pros
  arquivos na pasta do módulo. Nenhuma regra, pergunta ou lógica
  escrita ali.
- Peça 13, bloco `julgamentos`: cada pergunta de julgamento, com o
  momento, onde vale e o contexto de que precisa (o que a tarefa já
  fez; a cadeia do fluxo). O juiz lê as perguntas, os dados da ação e
  o formato da resposta pelos comandos de `scripts/consulta.sh`.
- Peça 5 ganha `superficie=acao` (nome da ação da ferramenta: proibir
  ou pedir confirmação); a confirmação pendente só sai depois de todo
  padrão conferido. A pasta de estado nunca é escrita pela IA.
- O arquivo de declaração do projeto é achado pela chave
  `conformidade.declaracoes` da configuração do git do projeto -- fonte
  única pros ganchos, vigias do git, `scripts/cadeia.sh` e
  `scripts/consulta.sh`. `scripts/instalar.sh <arquivo>` escreve essa
  chave e o `core.hooksPath` apontando pra `scripts/hooks` do módulo;
  não copia nada nem configura ferramenta de IA.
- O módulo trabalha sempre a partir da pasta principal do repositório
  (achada pelo git, de qualquer worktree): o arquivo de declaração, a
  pasta de estado e a pasta de tarefas são dela. Nada é copiado nem
  ligado em cada worktree; a lista de leitura obrigatória, declarada
  com caminhos da pasta principal, vale pelo mesmo arquivo na worktree
  onde a sessão trabalha.
- Peça 12, bloco `chamada` do arquivo de declaração: pasta de estado
  (`estado:`), expressão `jq` que acha cada dado na entrada recebida
  (`campo:`), nome de ação da ferramenta pra cada tipo de ação do
  módulo (`acao:` -- `terminal`, `ler`, `escrever`, `editar`,
  `buscar`, `livre`), e formato de cada saída (`saida:` -- `perguntar`
  e os avisos, e a resposta do juiz). Peça 10 ganha `worktree: pasta`,
  onde as pastas de tarefa nascem.
- Contrato de cada gancho: bloqueio é código de saída 2 com o motivo
  na saída de erro; aviso sai na saída padrão, no formato declarado
  pra aquele momento, ou em texto puro; `perguntar` sem formato
  declarado vira bloqueio.
- `scripts/consulta.sh`: consultas de leitura pros assistentes
  (branch de integração, arquivos e começo da tarefa, artefatos,
  sincronias, portões, padrões, julgamentos, dados da entrada, formato
  da resposta do juiz, arquivo de declaração, pasta de estado) e o
  registro de que a revisão de PR rodou.
- O repositório do módulo não guarda configuração de ferramenta de IA
  nenhuma; as regras dele ficam em `regras-proprias.md`, ligadas pela
  mesma chave do git.
- Sem modelo próprio de corpo de PR, a checagem do corpo do PR usa o
  modelo do módulo, lido da pasta dele. `session_start_sync_modulo.sh`
  sai: não existe cópia a sincronizar.

## Consequências

- Um projeto só chama o módulo no arquivo da ferramenta de IA dele
  (todos os ganchos, o juiz em três momentos, os assistentes); as
  regras que antes ficavam escritas nessa configuração (perguntas de
  julgamento, ação proibida, comandos proibidos ou que pedem
  confirmação) vão pro arquivo de declaração dele, com o bloco
  `chamada` no formato da ferramenta dele.
- Teste num projeto de teste com um formato de entrada e nomes de ação
  inventados, de nenhuma ferramenta real: sem `CONFORMIDADE_PROJETO`,
  bloqueia avisando da configuração; leitura obrigatória, releitura
  antes de editar, emoji em edição e em resposta, pergunta antes de
  comando no formato declarado, ação livre, autorização na mensagem e
  criação de pasta de tarefa, todos certos; vigias do git, consulta e
  cadeia acham a declaração pela chave do git. Num projeto real, com
  entrada simulada: ação proibida pelo nome barra antes de tudo;
  comando que mostra arquivo barra; busca de assistente pede
  confirmação no formato declarado; edição na pasta de estado barra
  mesmo autorizada; o juiz recebe as perguntas certas por momento e
  por arquivo, e o formato de resposta declarado. Dentro de uma
  worktree sem cópia nenhuma: a declaração e o estado vêm da pasta
  principal, e a leitura obrigatória feita na worktree vale.
- Teste da checagem do corpo do PR num projeto sem modelo próprio:
  corpo fora do modelo do módulo barra; corpo com todas as seções
  passa.
- Confirmação ao vivo, numa sessão real, pendente -- ver
  [tasks.md](../docs/tasks.md).

## Nota de acompanhamento, 28-12-2026

*Em resumo:* no commit, o juiz é chamado pelo vigia do git, pelo comando da linha `juiz:` do bloco `chamada`.

*Em detalhe técnico:* ver [decisions/0080](<0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).
