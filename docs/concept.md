# Concept — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Concept |
| Versão | 0.18.0 |
| Data | 01-01-2027 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Descreve o desenho pretendido do módulo — o que ele deve ser e como
> deve se comportar. É sempre o primeiro passo do módulo, com código
> já existente ou não -- guia o resto (`architecture.md`, `schemas/`,
> implementação).
>
> Se o módulo já tem código, `analysis.md`/`findings.md` checam, a
> qualquer momento, se esse código bate com o requisito que este
> arquivo descreve -- nunca o contrário: descobrir o que o código já
> faz não muda o que este arquivo diz que deveria fazer. Divergência
> vira pendência em `tasks.md`, resolvida corrigindo o código, nunca
> reescrevendo este arquivo pra bater com ele.
>
> Não é um relato de investigação (isso é `analysis.md`) nem uma lista
> de achados (isso é `findings.md`). Edita-se por cima pra ajustes
> pequenos ao mesmo desenho; se o conceito inteiro for repensado, este
> arquivo é substituído por um novo (a troca em si vira um registro em
> `decisions/`), não silenciosamente reescrito por cima do que havia
> antes.
>
> Cada seção segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> resumo simples primeiro, detalhe técnico depois.

## Índice
- [Escopo](#escopo)
- [Fluxo](#fluxo)
- [Limites reconhecidos](#limites-reconhecidos)
- [Controle de versão](#controle-de-versão)

## Escopo

*Em resumo:* este módulo é o mecanismo que transforma as regras do
arquivo de instruções do projeto hospedeiro em travas de verdade —
coisas que impedem uma ação errada de acontecer, em vez de instruções
que dependem só de serem lembradas numa sessão longa. Não decide
quais são as regras (isso é sempre desse arquivo) — decide como cada
regra já escrita lá é aplicada de verdade. Esse arquivo pode ter
qualquer nome ou caminho -- declarado pelo projeto (peça 1), nunca
adivinhado.

*Em detalhe técnico:* a fonte normativa deste módulo é o próprio
arquivo de instruções do projeto hospedeiro, direto -- sem um manual
separado descrevendo o sistema por cima dele: cada gancho, em
`ganchos/*.sh`, diz no próprio comentário que momento cobre e que
peça de declaração aplica -- essa citação,
junto ao código que a aplica, é a documentação de verdade. Manter as
duas coisas juntas, no mesmo arquivo, evita o risco já confirmado uma
vez neste módulo: um documento que descreve o sistema pode ficar
desatualizado ou até errado sobre o que o código realmente faz (ver
[findings.md](findings.md)), enquanto o comentário dentro do próprio
gancho não tem como divergir de si mesmo. Um projeto hospedeiro pode
manter, do lado de fora deste módulo, um checklist próprio cruzando
cada faixa de linha do arquivo de instruções dele contra o gancho real que a
aplica -- prova de cobertura, não narrativa, nunca distribuído junto
deste módulo por ser sempre específico de cada projeto (ver
[`COMO-USAR.md`, Prática recomendada](<../COMO-USAR.md#prática-recomendada-fora-do-que-o-módulo-checa-sozinho>)).

Dentro do escopo: qualquer regra do arquivo de instruções que dê pra checar como
fato objetivo (existe o arquivo? o texto bate com o padrão proibido?
a ordem de edição está certa?) vira script que confere e barra sem
perguntar nada; qualquer regra que dependa de entendimento ou opinião
nunca vira script -- ou é julgada pelo juiz do módulo
(`assistentes/juiz.md`), contra as perguntas que o projeto declara
(peça 13), olhando só o pedaço que recebe (a edição, por exemplo),
ou vira pergunta explícita devolvida a quem pediu a tarefa (portão,
peça 7). Bloqueio que só a pessoa resolve para o trabalho até a
próxima mensagem dela; o que a IA resolve fazendo o que o motivo pede
não para nada. O projeto pode declarar a lista do que roda no
terminal, e o resto é recusado (peça 15 -- ver
[decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)). A IA nunca mexe nas próprias regras -- a pasta do módulo,
o arquivo de regras, a ligação no git e o que o projeto declarar
protegido (peça 16) -- nem pula as conferências do git (ver
[decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>)); regra sobre o próprio histórico do git (branch
protegida, commit direto, formato de commit) fica garantida em camada
que nem depende de ferramenta de IA nenhuma estar rodando (vigias
nativos do git), e as perguntas de julgamento do commit também: o vigia
do git chama o juiz pelo comando que o projeto declara (`juiz:`, peça
12), sem saber que ferramenta ele abre -- ver
[decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>). Revisão de PR por julgamento
(completude, coerência do conjunto, qualidade de teste, valor fixo no
código) é um caso desse tipo -- assistentes próprios, chamados
manualmente, um por assunto (ver
[decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>)).
Conduzir a IA pelo fluxograma que o projeto declara também é deste
módulo (peça 17): em cada caixa, a IA faz o que as caixas já alcançadas
declaram, e o resto é barrado antes, pra pessoa liberar; cada caixa passa
com a condição dela cumprida; pular uma caixa é da pessoa; voltar atrás
reabre a caixa e as seguintes; e o resultado de cada portão aparece na
resposta da IA, onde a pessoa lê (ver
[decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>)).
O fluxograma segue a tarefa até a última caixa, mesmo fora da pasta dela,
e julga só o trabalho dela: o que chega de outras pessoas pelo remoto não
conta (ver [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>)).
A peça tem o próprio script, que o projeto liga à ferramenta de IA, e o
próprio bloco no arquivo de regras.

Fora do escopo: o conteúdo das regras em si — isso é sempre decisão de
quem escreve o arquivo de instruções, nunca deste módulo; e os pontos sem
solução técnica possível, listados em
[Limites reconhecidos](#limites-reconhecidos) abaixo.

**Zero opinião de projeto dentro do código do módulo.** Nenhum gancho
conhece nome de pasta, nome de documento, quantidade ou ordem de
artefato, frase proibida, ou exemplo de projeto algum — todo esse dado
é sempre declarado pelo projeto hospedeiro, nunca escrito dentro deste
módulo. Peças genéricas cobrem qualquer convenção desse tipo:
artefato com template de caminho e dependência; ponteiro-só-aponta;
último-da-sequência de um escopo; padrão exigido ou proibido num
recorte de texto; sincronia de estado entre dois artefatos; portão de
julgamento com pergunta e frase de confirmação livres; branch
protegida, por papel; pendência resolvida que vira ponteiro; pasta de
trabalho separada; lembretes; a chamada (como o projeto chama o
módulo); julgamentos por IA; gabaritos de texto (mensagem de commit,
corpo de PR), que o projeto guarda e declara, sem nenhum gabarito
dentro do módulo; a lista de comandos permitidos no terminal; os
caminhos protegidos; o fluxograma, caixa a caixa; e a descoberta do
próprio arquivo de declaração do projeto
hospedeiro, sem adivinhar nome de arquivo. Cada uma das peças 1 a
14 nasce de um ponto que antes tinha o dado do projeto escrito
direto no código deste módulo — sintaxe completa, exemplos de uso e o
mapeamento item a item com o código anterior em `COMO-USAR.md` e nas
ADRs correspondentes (decisions/0039 a 0049, 0052 a 0054, 0061, 0070).
Projeto hospedeiro sem nenhuma declaração: nenhuma regra é aplicada —
nem "nunca usar emoji", que também é declaração do projeto (ver
`COMO-USAR.md`). O mesmo
princípio vale pros assistentes em `assistentes/` (juiz, quatro
revisores de PR, `fiscal-das-instrucoes`): cada um descobre a convenção declarada em
tempo de execução, nunca com nome de pasta, documento ou branch
escrito no próprio prompt (ver decisions/0051). Todo gancho, inclusive
o de julgamento, é do módulo: o projeto só declara a pergunta (peça
13) e chama o juiz. E vale também pra ferramenta de IA:
o módulo não conhece nenhuma -- formato de entrada, nome de cada ação
e formato de saída são declarados pelo projeto (peça 12, `chamada`),
e cada gancho tem o nome do momento que cobre, nunca de evento de
ferramenta (decisions/0066).

**O projeto hospedeiro só configura, nunca carrega o módulo.** O
projeto chama o módulo na pasta dele; nada do módulo é copiado pra
dentro do projeto, e nada do projeto vai pra dentro do módulo. Do lado
do projeto fica só configuração: o arquivo de declaração (achado pela
chave `conformidade.declaracoes` da configuração do git do projeto) e
o arquivo do próprio projeto que configura a ferramenta de IA dele,
que só chama os ganchos, o juiz e os assistentes na pasta do módulo --
nenhuma regra, pergunta ou lógica escrita ali. Essa ligação é
sempre feita pelo projeto, nunca pelo módulo, e o módulo não guarda
configuração de ferramenta de IA nenhuma, nem pro próprio repositório
-- ver [decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>).
Os assistentes e os vigias nativos do git acham a biblioteca do módulo
pela própria pasta. Nada fica em cada worktree: o módulo acha pelo git
a pasta principal do repositório, de qualquer worktree, e é dela que
lê a declaração e onde guarda o estado.

## Fluxo

*Em resumo:* pra saber o que cada gancho faz e por que, o lugar certo
é o próprio arquivo dele -- não um índice à parte.

*Em detalhe técnico:*

| Assunto | Onde está |
|---|---|
| Cada gancho (que momento cobre, que peça de declaração aplica) | `ganchos/*.sh`, comentário no topo de cada arquivo |
| Funções compartilhadas (leitura da entrada pelo mapa do projeto, `AUTORIZO-TRAVA`, normalização de caminho) | `ganchos/lib/common.sh` |
| As peças de declaração do projeto hospedeiro | `ganchos/lib/convencao.sh` |
| Qual gancho cobre qual momento, e como o projeto os liga | [`MANUAL.md`](<../MANUAL.md>) |
| Vigias nativos do git (rodam pra qualquer commit, de qualquer ferramenta) | `scripts/hooks/*` |
| Assistentes (juiz, revisão de PR, fiscal de meio de tarefa) | `assistentes/*.md` |
| Layout completo de arquivos | [`architecture.md`](architecture.md) |
| Achados confirmados por teste ao vivo | [`findings.md`](findings.md) |
| Armadilhas de ferramenta/ambiente já encontradas | [`pitfalls.md`](pitfalls.md) |

Qualquer mudança de comportamento deste módulo começa relendo o
arquivo de instruções do projeto hospedeiro, nunca um resumo dele --
`concept.md` só existe pra dar a este módulo o ponto de entrada que
todo módulo tem (ver
[Convenções, Como navegar](<../CONVENCOES.md#como-navegar>)). Divergência entre o código
deste módulo e o que esse arquivo decide vira achado em
`findings.md`, resolvida corrigindo o gancho, nunca reescrevendo o
arquivo de instruções pra bater com o que o gancho já faz.

## Limites reconhecidos

*Em resumo:* cinco pontos ficam sem garantia técnica plena, cada um por
um motivo específico — dois sem solução possível (provar entendimento
genuíno; confirmar que um teste manual, o preview isolado, funcionou
de verdade), um terceiro que depende de entender semântica de código
(se uma escolha real entre alternativas aconteceu), nunca só fato
mecânico; e dois que dependem do que a ferramenta entrega e do momento
em que a conferência roda (de quem é cada mensagem; o que um comando de
terminal faz, visto só depois de feito). Assistente (chamado pela IA principal, ou verificador de
julgamento) que só lê passa pelas travas de leitura, e a leitura dele
nunca conta como da sessão principal -- ver
[decisions/0067](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>);
assistente do módulo só faz o que a lista `pode:` do arquivo dele
declara, e o resto é barrado -- ver
[decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>);
nenhum gancho lê a conversa inteira; o único assistente chamado por
script é o juiz do commit, pelo vigia do git, só com a mensagem e o que
vai pro commit, reconhecido pela variável `CONFORMIDADE_ASSISTENTE`.
Motivo completo da forma atual:
[decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>).

**Provar entendimento genuíno.** Dá pra forçar a ação -- ler o
arquivo antes de editar -- mas não dá pra garantir que quem leu
entendeu de verdade o que leu. Limite epistêmico, não algo que uma
ferramenta resolve. O que dá pra conferir é o resultado: a cada
edição, o juiz do módulo confere o texto novo contra a cadeia do fluxo
daquele documento, dada pela declaração do projeto -- ver [decisions/0068](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>).

**Confirmar que o teste no preview funcionou de verdade.** Quando o
arquivo de instruções do projeto hospedeiro não define nenhum sinal
observável de sucesso pro teste isolado (nem código de saída, nem
arquivo de log, nem suíte de teste), não existe evidência pra nenhum
gancho capturar. O registro automático de preview só grava que o
ambiente subiu e desceu (sinal fraco). No dia em que o projeto hospedeiro declarar um sinal
concreto pra isso, essa checagem vira mecânica.

**Escolher entre alternativas reais dentro do código, sem nenhum
documento editado junto.** O portão de julgamento "escolha sem decisão
registrada" (peça 7) só dispara quando um artefato de documento é
editado no mesmo escopo -- não existe forma mecânica de inferir, a
partir de um diff de código puro, se ele representa uma escolha real
entre alternativas ou só a implementação direta de algo já decidido
(distinguir as duas coisas é julgamento, não fato observável). O
projeto hospedeiro pode mitigar, mecanicamente, a parte observável
disso -- declarar também um portão por contagem (peça 7, segunda
forma) sobre o código do módulo, garantindo que a pergunta sempre
aparece quando código muda, mesmo sem documento tocado junto (ver
`COMO-USAR.md`, peça 7) -- mas quem responde continua sendo sempre
humano; o mecanismo nunca decide sozinho se a escolha foi real. Motivo
completo: [decisions/0054](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>).

**Saber se uma mensagem é mesmo da pessoa.** Toda frase de liberação
(`AUTORIZO-TRAVA`, a de branch protegida, a de cada portão) e o fim da
espera depois de uma trava que só a pessoa resolve dependem de a
mensagem que chega ao momento "a pessoa mandou uma mensagem" ser mesmo
dela. O módulo só sabe o que a ferramenta entrega nesse momento: se a
ferramenta o chama também pra mensagem que ninguém digitou -- aviso de
tarefa agendada, de assistente terminando em segundo plano, mensagem de
outra sessão -- e não diz a origem, o módulo trata essa mensagem como da
pessoa (ver [findings.md](<findings.md#2026-12-31-mensagem-que-nao-e-da-pessoa-contava-como-da-pessoa>)).
Garantia determinística só do lado do projeto: a ferramenta não gerar
mensagem automática na sessão, ou entregar a origem de cada mensagem --
ver `COMO-USAR.md`, [Pra valer sem brecha](<../COMO-USAR.md#pra-valer-sem-brecha-o-que-o-projeto-faz>).

**Saber o que um comando de terminal faz pelo texto dele.** Reconhecer no
texto de um comando, antes de ele rodar, o que ele vai fazer é ler formas:
o módulo segue a gramática do shell, do git e do gh (aspas, opção
abreviada, apelido, opção que leva valor), mas uma forma que esconde o
programa (outro programa que o roda, texto montado por um código, nome numa
variável, pasta trocada antes) não aparece no texto. Por isso a trava pelo
texto é só o aviso mais cedo, e a garantia é o que mudou de verdade: o
próprio git confere a mensagem e o conteúdo de cada commit e o envio que
reescreveria uma branch protegida, nos vigias dele
([decisions/0089](<../decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>));
e, depois de cada ação e no fim de cada resposta, o módulo compara o estado
de agora com o da última conferência -- caminho protegido, branch
protegida, commit que não passou pelos vigias, o que a branch de integração
recebeu, o que fica fora da pasta de tarefa, PR aberto
([decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)).
O que a garantia não evita é que a coisa aconteça: ela é vista depois, e só
a pessoa decide se desfaz ou mantém. O mesmo vale pro que um comando
declarado numa caixa do fluxograma (peça 17) escreve sozinho: não aparece no
texto dele, só no que muda no projeto, depois -- e, se o mesmo comando muda
a IA de pasta, o que ele escreve na pasta nova fica fora da comparação, que
ali começa do zero ([decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>)).

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 27-08-2026 | Criação inicial -- módulo formalizado a partir do sistema de conformidade já existente em `.claude/hooks/`/`MANUAL.md`, sem repetir o conteúdo, só apontando pra ele como fonte normativa. | Criação inicial do módulo |
| 0.2.0 | 27-08-2026 | Limites reconhecidos: terceiro ponto acrescentado (bloqueio real do evento `Stop` por gancho `agent`/`prompt`, mecanismo experimental sem confirmação oficial). | Resolução de [decisions/0008](<../decisions/0008-formato-de-bloqueio-nos-ganchos-de-julgamento-do-stop.md>) |
| 0.3.0 | 28-08-2026 | Limites reconhecidos, terceiro ponto reescrito: formato de resposta de todo gancho `agent`/`prompt` corrigido (era o formato de um gancho comum, por engano); dois ganchos `agent` removidos por completo; acrescentado o limite de acesso a ferramenta depender do modo automático da sessão, confirmado ao vivo. | Resolução de [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>) |
| 0.4.0 | 29-08-2026 | Escopo acrescido: revisão de PR por julgamento, feita por assistentes chamados manualmente. | Resolução de [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>) |
| 0.5.0 | 10-09-2026 | Escopo descreve o checklist de cobertura como prática recomendada de cada projeto hospedeiro, nunca arquivo distribuído com este módulo. | Resolução de [decisions/0034](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>) |
| 0.6.0 | 19-12-2026 | Escopo acrescido: sete peças genéricas de convenção de projeto (artefato, ponteiro-só-aponta, último-da-sequência, padrão exigido ou proibido, sincronia de estado, portão de julgamento, descoberta do arquivo de instruções) -- o módulo deixa de conhecer nome de pasta, documento, quantidade, ordem ou frase de projeto algum. | Resolução de [decisions/0039](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>) a [decisions/0049](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>) |
| 0.7.0 | 19-12-2026 | Limites reconhecidos: referência a um script específico trocada pela descrição do papel (independente de quantos arquivos ou qual despachante o implementa). | Resolução de [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>) |
| 0.8.0 | 19-12-2026 | Escopo: princípio "zero opinião de projeto" estendido aos quatro ganchos tipo `agent` e aos assistentes em `.claude/agents/`, que passam a descobrir a convenção declarada em tempo de execução. | Resolução de [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>) |
| 0.9.0 | 19-12-2026 | Escopo: duas peças novas (branch protegida por papel; pendência resolvida vira ponteiro), nove no total -- toda citação restante de `CLAUDE.md`/nome de branch fixo em `concept.md` trocada por referência genérica ao arquivo de instruções do projeto hospedeiro. Limites reconhecidos: quarto ponto acrescentado (escolha real sem documento tocado, mitigada por portão de contagem sobre código, nunca garantida por completo). | Resolução de [decisions/0052](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>) a [decisions/0054](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>) |
| 0.10.0 | 19-12-2026 | Limites reconhecidos: limite de acesso a ferramenta no modo automático deixa de existir -- nenhum gancho nativo `agent` sobra no módulo; os dois papéis que ainda dependiam de segunda opinião de IA passam a chamar subagente real, nunca gancho nativo. Dois ganchos de julgamento (checador geral do `Stop`; termo técnico) removidos por inutilidade confirmada pelo condutor. Peça 2 ganha `depende-de-escrita=`, distinta de `depende-de=` (leitura). | Resolução de [decisions/0055](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>) a [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) |
| 0.11.0 | 21-12-2026 | Junção das duas versões paralelas do módulo numa só: julgamento de edição volta a ser gancho tipo `agent`, sem leitura da conversa e sem subagente a mando de script; formato de entrada isolado em tradutores (`hook_*`); projeto hospedeiro só configura, nunca carrega o módulo; nenhuma regra de projeto fica no código -- peças 10 (pasta de trabalho) e 11 (lembretes) novas, vocabulário de padrões ampliado. | Resolução de [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>) e [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) |
| 0.12.0 | 21-12-2026 | Escopo: o projeto chama o módulo na pasta dele, nada copiado, e o módulo não conhece ferramenta de IA nenhuma -- o projeto declara como a ferramenta dele entrega cada dado e recebe cada aviso (peça 12, `chamada`), e só chama os ganchos no próprio arquivo dele; todo gancho é do módulo, inclusive o juiz das perguntas que o projeto declara (peça 13); declaração e estado ficam na pasta principal do repositório, nada em cada worktree. Limites reconhecidos: assistente só lendo passa pelas travas de leitura; a coerência do texto novo com a cadeia do fluxo é conferida a cada edição, nunca pela memória da IA. | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) |
| 0.13.0 | 21-12-2026 | Escopo: catorze peças -- gabaritos de texto (mensagem de commit, corpo de PR) guardados e declarados pelo projeto, sem nenhum gabarito nem caminho de gabarito dentro do módulo. | Resolução de [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>) |
| 0.14.0 | 27-12-2026 | Limites reconhecidos: assistente do módulo só faz o que a lista `pode:` do arquivo dele declara; escopo: bloqueio que só a pessoa resolve para o trabalho até a mensagem seguinte, dezesseis peças com a lista de comandos permitidos no terminal e os caminhos protegidos; a IA nunca mexe nas próprias regras. | Resolução de [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>), [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) e [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>) |
| 0.15.0 | 28-12-2026 | Escopo: o vigia do git cobre o commit direto em branch protegida e julga o commit pelo comando do juiz que o projeto declara; Limites reconhecidos: o único assistente chamado por script é o juiz do commit, pelo vigia do git. | Resolução de [decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>) e [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.16.0 | 31-12-2026 | Limites reconhecidos: dois pontos novos -- saber se uma mensagem é mesmo da pessoa, e saber o que um comando de terminal faz pelo texto dele; a garantia vem dos vigias do git e do que mudou de verdade desde a última conferência. | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
| 0.17.0 | 01-01-2027 | Escopo: peça nova -- o fluxograma do projeto conduz a IA caixa a caixa, barrando antes o que as caixas alcançadas não declaram, com pulo só pela pessoa, reabertura ao voltar atrás e o resultado de cada portão na resposta; peças sem contagem fixa; Limites reconhecidos: o que um comando declarado numa caixa escreve sozinho, visto pelo efeito depois. | Resolução de [decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>) |
| 0.18.0 | 01-01-2027 | Escopo: o fluxograma segue a tarefa até a última caixa, mesmo fora da pasta dela, e o que chega pelo remoto não é trabalho da tarefa; Limites reconhecidos: o que um comando escreve na pasta para onde muda a IA fica fora da comparação. | Resolução de [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>) |
