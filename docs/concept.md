# Concept — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Concept |
| Versão | 0.14.0 |
| Data | 21-12-2026 |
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
qualquer nome ou caminho -- descoberto por marcador dedicado (peça 1),
nunca adivinhado.

*Em detalhe técnico:* a fonte normativa deste módulo é o próprio
arquivo de instruções do projeto hospedeiro, direto -- sem um manual
separado descrevendo o sistema por cima dele: cada gancho, em
`.claude/hooks/*.sh` e `.claude/settings.json`, cita no próprio
comentário qual regra exata desse arquivo ele aplica -- essa citação,
junto ao código que a aplica, é a documentação de verdade. Manter as
duas coisas juntas, no mesmo arquivo, evita o risco já confirmado uma
vez neste módulo: um documento que descreve o sistema pode ficar
desatualizado ou até errado sobre o que o código realmente faz (ver
[findings.md](findings.md)), enquanto o comentário dentro do próprio
gancho não tem como divergir de si mesmo. Um projeto hospedeiro pode
manter, do lado de fora deste módulo, um checklist próprio cruzando
cada faixa de linha do `CLAUDE.md` dele contra o gancho real que a
aplica -- prova de cobertura, não narrativa, nunca distribuído junto
deste módulo por ser sempre específico de cada projeto (ver
[`COMO-USAR.md`, Prática recomendada](<../COMO-USAR.md#prática-recomendada-fora-do-que-o-módulo-checa-sozinho>)).

Dentro do escopo: qualquer regra do `CLAUDE.md` que dê pra checar como
fato objetivo (existe o arquivo? o texto bate com o padrão proibido?
a ordem de edição está certa?) vira script que confere e barra sem
perguntar nada; qualquer regra que dependa de entendimento ou opinião
nunca vira script -- ou é julgada por um gancho tipo `agent`, com uma
pergunta só, olhando só o pedaço que recebe (a edição, por exemplo),
ou vira pergunta explícita devolvida a quem pediu a tarefa (portão,
peça 7); regra sobre o próprio histórico do git (branch
protegida, formato de commit) fica garantida em camada que nem
depende do Claude Code estar rodando. Revisão de PR por julgamento
(completude, coerência do conjunto, qualidade de teste, valor fixo no
código) é um caso desse tipo -- assistentes próprios, chamados
manualmente, um por assunto (ver
[decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>)).

Fora do escopo: o conteúdo das regras em si — isso é sempre decisão de
quem escreve o `CLAUDE.md`, nunca deste módulo; e os pontos sem
solução técnica possível, listados em
[Limites reconhecidos](#limites-reconhecidos) abaixo.

**Zero opinião de projeto dentro do código do módulo.** Nenhum gancho
conhece nome de pasta, nome de documento, quantidade ou ordem de
artefato, frase proibida, ou exemplo de projeto algum — todo esse dado
é sempre declarado pelo projeto hospedeiro, nunca escrito dentro deste
módulo. Onze peças genéricas cobrem qualquer convenção desse tipo:
artefato com template de caminho e dependência; ponteiro-só-aponta;
último-da-sequência de um escopo; padrão exigido ou proibido num
recorte de texto; sincronia de estado entre dois artefatos; portão de
julgamento com pergunta e frase de confirmação livres; branch
protegida, por papel; pendência resolvida que vira ponteiro; pasta de
trabalho separada; lembretes; e a descoberta do próprio arquivo de
instruções do projeto hospedeiro, sem adivinhar nome de arquivo. Cada
peça nasce de um ponto que antes tinha o dado do projeto escrito
direto no código deste módulo — sintaxe completa, exemplos de uso e o
mapeamento item a item com o código anterior em `COMO-USAR.md` e nas
ADRs correspondentes (decisions/0039 a 0049, 0052 a 0054, 0061).
Projeto hospedeiro sem nenhuma declaração: nenhuma regra é aplicada —
nem "nunca usar emoji", que também é declaração do projeto (ver
`COMO-USAR.md`). O mesmo
princípio vale pros assistentes em `.claude/agents/` (quatro revisores
de PR, `fiscal-claude-md`): cada um descobre a convenção declarada em
tempo de execução, nunca com nome de pasta, documento ou branch
escrito no próprio prompt (ver decisions/0051). Ganchos tipo `agent`
de julgamento são configuração do projeto (a pergunta de cada um é
regra dele), nunca parte do modelo de configuração deste módulo. E vale também pro formato de entrada da ferramenta de
IA hospedeira: só os tradutores `hook_*` de `lib/common.sh` conhecem a
forma real do dado que chega a cada gancho (decisions/0058).

**O projeto hospedeiro só configura, nunca carrega o módulo.** O
projeto chama o módulo na pasta dele; nada do módulo é copiado pra
dentro do projeto, e nada do projeto vai pra dentro do módulo. Do lado
do projeto fica só configuração (o arquivo de declaração apontado por
`.claude/instrucoes-caminho`, o `settings.json` que chama os ganchos
na pasta do módulo, o `settings.local.json` que lista a pasta do
módulo pro Claude Code carregar os assistentes e o comando de revisão,
o marcador `.claude/conformidade-caminho`). Tudo que precisa achar a
biblioteca do módulo (assistentes, ganchos nativos do git) acha pelo
marcador. O `.claude/settings.json` do próprio módulo é só a
configuração do repositório do módulo -- inclusive o julgamento dele
--, nunca levada pros projetos. Ver
[decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>).

## Fluxo

*Em resumo:* pra saber o que cada gancho faz e por que, o lugar certo
é o próprio arquivo dele -- não um índice à parte.

*Em detalhe técnico:*

| Assunto | Onde está |
|---|---|
| Cada gancho do Claude Code (o que faz, qual regra do arquivo de instruções aplica) | `.claude/hooks/*.sh`, comentário no topo de cada arquivo |
| Funções compartilhadas (tradutores do formato de entrada, `AUTORIZO-TRAVA`, normalização de caminho) | `.claude/hooks/lib/common.sh` |
| As onze peças de declaração do projeto hospedeiro | `.claude/hooks/lib/convencao.sh` |
| Qual gancho liga a qual evento do Claude Code | `.claude/settings.json` |
| Hooks nativos do git (rodam fora do Claude Code, pra qualquer ferramenta) | `scripts/hooks/*` |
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

*Em resumo:* três pontos ficam sem garantia técnica plena, cada um por
um motivo específico — dois sem solução possível (provar entendimento
genuíno; confirmar que um teste manual, o preview isolado, funcionou
de verdade), um terceiro que depende de entender semântica de código
(se uma escolha real entre alternativas aconteceu), nunca só fato
mecânico. Assistente (subagente, ou o verificador de um gancho tipo
`agent`) que só lê passa pelas travas de leitura, e a leitura dele
nunca conta como da sessão principal -- ver
[decisions/0067](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>);
nenhum gancho lê a conversa inteira, nem chama subagente a mando de
script.
Motivo completo da forma atual:
[decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>).

**Provar entendimento genuíno.** Dá pra forçar a ação -- ler o
arquivo antes de editar -- mas não dá pra garantir que quem leu
entendeu de verdade o que leu. Limite epistêmico, não algo que uma
ferramenta resolve. O que dá pra conferir é o resultado: a cada
edição, um agente julga o texto novo contra a cadeia do fluxo daquele
documento, dada pela declaração do projeto -- ver [decisions/0068](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>).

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
| 0.12.0 | 21-12-2026 | Escopo: o projeto chama o módulo na pasta dele, nada copiado pra dentro do projeto; o `settings.json` do módulo é só a configuração do repositório do módulo. | Resolução de [decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>) |
| 0.13.0 | 21-12-2026 | Limites reconhecidos: assistente só lendo passa pelas travas de leitura, e a leitura dele nunca conta como da sessão principal. | Resolução de [decisions/0067](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>) |
| 0.14.0 | 21-12-2026 | Limites reconhecidos: a coerência do texto novo com a cadeia do fluxo é conferida a cada edição por um agente, nunca pela memória da IA. | Resolução de [decisions/0068](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>) |
