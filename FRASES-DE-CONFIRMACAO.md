# Frases de confirmação e AUTORIZO-TRAVA

| Campo | Valor |
|---|---|
| Licença | Todos os direitos reservados — ver [LICENSE](LICENSE) |

Guia rápido de todas as frases que destravam algum bloqueio automático
deste módulo (`ganchos/`) — o que cada uma libera, e quando
usar cada uma. Só cinco frases são do próprio módulo; todas as outras
são declaradas por cada projeto, no próprio arquivo de declaração.

Sempre digitadas por você, na sua mensagem, nunca pela IA — nenhuma
delas é reconhecida se vier de dentro de uma ação que a IA executa
(um comando, o conteúdo de um arquivo), nem numa sessão de assistente
do módulo (o juiz chamado pelo vigia do git, por exemplo): a mensagem
que chega ali é a chamada do módulo, nunca a sua. Cada uma vale só pra sua
mensagem imediata: se a mensagem seguinte não repetir a frase, o
bloqueio volta a valer normalmente, sem ficar "pendurado" de uma
mensagem pra outra. `AUTORIZO-TRAVA` é ainda mais estreita: libera só
a trava que acabou de barrar uma ação, só naquela ação, uma vez (ver
[decisions/0073](<decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>)).
As três do fluxograma (peça 17) são reconhecidas pelo script dele, cada
uma no começo de uma linha da mensagem (no meio da linha, como em "não
AUTORIZO-PULAR-CAIXA: x", não vale, e a IA é avisada); todas as linhas com
frase valem, na ordem da mensagem, e cada uma tem aviso pra IA.
`AUTORIZO-FLUXO` libera uma ação que ele barrou, uma vez; as outras duas
decidem sobre a caixa inteira, que fica pulada ou confirmada até reabrir,
quando muda o que é dela ou de uma caixa anterior.
Depois de uma trava que só a pessoa resolve, nenhuma ação passa até a
sua próxima mensagem, com a frase ou sem ela (ver
[decisions/0074](<decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>)).

**Só vale mensagem que é mesmo da pessoa:** o módulo reconhece a frase
na mensagem que a ferramenta entrega no momento "a pessoa mandou uma
mensagem". Se a ferramenta chama esse momento também pra mensagem que
ninguém digitou (aviso de tarefa agendada, de assistente em segundo
plano, mensagem de outra sessão) sem dizer a origem, uma frase dentro
dela libera como se fosse da pessoa, e qualquer uma delas encerra a
espera depois de uma trava que só a pessoa resolve. O projeto evita isso
desligando, na ferramenta, o que gera essas mensagens (ver
[COMO-USAR.md, Pra valer sem brecha](<COMO-USAR.md#pra-valer-sem-brecha-o-que-o-projeto-faz>)).

**Formato exigido:** o texto depois dos dois-pontos (`AUTORIZO-TRAVA:`)
ou antes da palavra final (`..., confirmado`) precisa ter conteúdo de
verdade — reticências (`...`), o texto de exemplo `<motivo>` sem nada
real escrito, ou frase vazia não contam, mesmo que a frase apareça
citada dentro de outro contexto (contando uma história, por exemplo).
Uma vírgula faltando ou sobrando, dentro da frase de confirmação, não
atrapalha — é tolerada.

**Exceção dentro da exceção:** `AUTORIZO-TRAVA` serve pra qualquer
trava liberável — com uma exceção de propósito: os dois pontos que
bloqueiam reescrever histórico ou commitar direto numa branch
protegida (peça 8, lib/convencao.sh — nome real declarado no arquivo
de instruções do projeto hospedeiro, nunca fixo aqui) nunca aceitam
`AUTORIZO-TRAVA`, mesmo que a pessoa escreva a frase — é a ação mais
difícil de desfazer deste projeto (histórico reescrito ou commit
direto numa branch compartilhada), grave demais pra destravar com a
mesma frase genérica usada o tempo todo pra heurística de rotina. Só a
frase própria, listada abaixo, resolve esses dois pontos.

| Frase | Quando aparece | O que ela libera |
|---|---|---|
| `AUTORIZO-TRAVA: <motivo real>` | Depois de qualquer trava liberável barrar uma ação — exceto os pontos de branch protegida e os padrões declarados com `absoluto=sim`. | Só a trava que barrou, só naquela ação, uma vez — o aviso diz qual. Se a mesma ação esbarrar noutra trava, essa pede outra frase. Nunca muda regra nenhuma. |
| `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA: <motivo real>` | `ganchos/antes-da-acao.sh`, seção 3b — reescrever ou apagar a história de uma branch declarada protegida, estando nela ou nomeando-a (`rebase`, `commit --amend`, `reset` que leva a branch a outro commit, `push` forçado ou que apaga, `branch -f`/`-D`/`-M`, `update-ref`, `checkout -B` -- lista completa na peça 8 de `COMO-USAR.md`), ou `git commit` direto nela; e o vigia do git `scripts/hooks/pre-commit`, no commit direto. | Libera só esses dois pontos, só pra essa tentativa — nunca libera o resto do gancho nem qualquer outra trava. No vigia do git, só o commit direto que a IA foi fazer naquela sessão, uma vez; commit direto feito fora da IA continua barrado. |
| Frase declarada em `frase-sobrescrever:` (peça 8) | Mesmo ponto da linha acima. | Mesmo efeito da frase acima — sinônimo escolhido pelo projeto. |
| Frase declarada em `confirmacao=` de cada `portao:` (peça 7) | Quando o portão daquele projeto dispara (pergunta declarada em `pergunta=`). | Confirma só aquele portão, só pra essa mensagem. |
| `AUTORIZO-PULAR-CAIXA: <caixa>` | Quando a IA, barrada pelo fluxograma (peça 17), para e explica por que acha que uma caixa atual não se aplica. | Pula só essa caixa, só se ela é atual, até ela reabrir. Frase pra outra caixa não vale, e a IA recebe o aviso. Várias, uma por linha, pulam uma depois da outra. |
| `CONFIRMO-CAIXA: <caixa>` | Quando uma caixa atual do fluxograma pede a confirmação da pessoa (caixa com `pergunta=`, o texto que a IA pergunta). | Confirma só essa caixa, só se ela é atual, até ela reabrir. |
| `AUTORIZO-FLUXO: <motivo real>` | Depois de o fluxograma barrar uma ação -- de uma caixa adiante ou fora do fluxo. | Só a última ação que o fluxograma barrou, uma vez; as caixas ficam como estão. |

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 29-08-2026 | Criação — tabela com as seis frases de confirmação/`AUTORIZO-TRAVA` reconhecidas, quando cada uma aparece e o que libera. | Pedido direto, depois de confusão ao vivo sobre o formato exato de cada frase |
| 0.2.0 | 18-12-2026 | Acrescentada `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN`, exceção própria pros dois pontos de `pre_git_rules.sh` que nunca aceitaram `AUTORIZO-TRAVA`. | Resolução de decisions/0037 |
| 0.3.0 | 19-12-2026 | `AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN` renomeada pra `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA` -- a frase em si não cita mais nome de branch, que passa a vir só da declaração no arquivo de instruções (peça 8). | Resolução de decisions/0053 |
| 0.4.0 | 21-12-2026 | Frases de confirmação de cada projeto saem da tabela -- passam a ser só as declaradas por ele (`confirmacao=` de cada portão, `frase-sobrescrever:`); ficam as duas frases do próprio módulo; ganchos citados pela pasta `ganchos/`. | Resolução de [decisions/0061](<decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) |
| 0.5.0 | 27-12-2026 | `AUTORIZO-TRAVA` libera só a trava que barrou, só naquela ação, uma vez; depois de trava que só a pessoa resolve, nenhuma ação passa até a mensagem seguinte. | Resolução de [decisions/0073](<decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>) e [decisions/0074](<decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) |
| 0.6.0 | 28-12-2026 | A frase de sobrescrever branch protegida libera também, no vigia do git, o commit direto que a IA foi fazer naquela sessão, uma vez; nenhuma frase vale numa sessão de assistente do módulo. | Resolução de [decisions/0077](<decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>) e [decisions/0080](<decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.7.0 | 31-12-2026 | A frase de sobrescrever branch protegida passa a valer também pras outras formas de reescrever ou apagar a história dela, inclusive nomeando-a de outra branch; toda frase só vale se a mensagem é mesmo da pessoa, e o projeto desliga na ferramenta o que gera mensagem automática. | Resolução de [decisions/0081](<decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) |
| 0.8.0 | 01-01-2027 | Três frases novas do módulo, do fluxograma (peça 17): `AUTORIZO-PULAR-CAIXA` e `CONFIRMO-CAIXA`, valendo pra uma caixa atual até ela reabrir, e `AUTORIZO-FLUXO`, pra uma ação barrada pelo fluxograma. | Resolução de [decisions/0091](<decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>) |
| 0.9.0 | 01-01-2027 | As três frases do fluxograma valem no começo de uma linha da mensagem, todas as da mensagem, na ordem, cada uma com aviso pra IA; no meio da linha, não valem. | Resolução de [decisions/0092](<decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>) |
