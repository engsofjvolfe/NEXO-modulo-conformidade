# Manual — como usar o módulo de conformidade

| Campo | Valor |
|---|---|
| Licença | Todos os direitos reservados — ver [LICENSE](LICENSE) |

O módulo transforma as regras escritas de um projeto em travas: antes
de a IA agir, ele confere as regras e, se alguma for quebrada, barra a
ação e diz por quê. Serve pra qualquer projeto e qualquer ferramenta
de IA que consiga rodar um comando em cada momento do trabalho. O
módulo fica na pasta dele; o projeto só configura os próprios
arquivos.

Precisa de `bash`, `git` e `jq` instalados.

## 1. Criar o arquivo de regras do projeto

Um arquivo markdown, em qualquer pasta do projeto (por exemplo
`docs/conformidade.md`). Tudo o que o módulo aplica mora nele, em
blocos entre duas linhas marcadoras. O único bloco obrigatório é o
`chamada`, que ensina o módulo a conversar com a ferramenta de IA do
projeto:

```
<!-- conformidade-chamada-inicio -->
estado: .conformidade-estado
campo: sessao .session_id
campo: acao .action
campo: pasta-atual .cwd
campo: comando .input.command
campo: arquivo .input.path
campo: conteudo-novo .input.content
acao: terminal run_command
acao: ler read_file
acao: escrever write_file
<!-- conformidade-chamada-fim -->
```

Os nomes à direita (`.session_id`, `run_command`...) são só exemplo:
troque pelos que a documentação da sua ferramenta de IA usa.

- `estado:` -- pasta, relativa à pasta principal do repositório, onde
  o módulo anota o que cada sessão leu, editou e autorizou.
- `campo:` -- onde está cada dado dentro da informação que a
  ferramenta entrega a cada momento (expressão `jq`).
- `acao:` -- que nome a ferramenta dá a cada tipo de ação.
- `saida:` (opcional) -- como a ferramenta quer receber um aviso ou um
  pedido de confirmação.
- `juiz:` (opcional) -- o comando que roda o juiz do módulo fora da
  ferramenta: recebe na entrada padrão o texto de chamada e os dados, e
  devolve na saída padrão a resposta final. Com ele e uma pergunta de
  julgamento do momento commit, o vigia do git julga todo commit.

Lista completa de dados, tipos de ação e saídas:
[COMO-USAR.md, peça 12](<COMO-USAR.md#peça-12--chamada-como-o-projeto-chama-o-módulo>).

## 2. Rodar o instalador, uma vez

Da pasta raiz do projeto:

```
/caminho/do/modulo/scripts/instalar.sh docs/conformidade.md
```

Isso só anota, na configuração do git do projeto, onde está o arquivo
de regras, e liga os vigias do git (conferem commit, envio e rebase,
com ou sem IA: a mensagem pelos padrões declarados, o commit direto em
branch protegida e, com `juiz:`, as perguntas de julgamento do commit).

## 3. Ligar a ferramenta de IA aos ganchos

No arquivo onde o projeto configura a ferramenta de IA dele, mande
rodar, em cada momento, o gancho correspondente da pasta
`ganchos/` do módulo, sempre dizendo onde fica o projeto (a pasta
principal ou qualquer worktree dela: o módulo acha sozinho a pasta
principal, e lê as regras de lá -- nada a copiar pra cada worktree):

```
CONFORMIDADE_PROJETO="/caminho/do/projeto" bash /caminho/do/modulo/ganchos/antes-da-acao.sh
```

| Momento | Gancho |
|---|---|
| Antes de cada ação da IA | `antes-da-acao.sh` |
| Depois de cada ação da IA | `depois-da-acao.sh` |
| A pessoa mandou uma mensagem | `mensagem-da-pessoa.sh` |
| Começo de sessão nova | `inicio-da-sessao.sh` e `conferir-leitura-obrigatoria.sh` |
| Sessão retomada | `conferir-leitura-obrigatoria.sh` |
| Conversa resumida pela ferramenta | `conversa-resumida.sh` |
| Fim de cada resposta | `fim-da-resposta-fatos.sh` e `fim-da-resposta-padroes.sh` |
| Fim da sessão | `fim-da-sessao.sh` |
| Criar pasta de tarefa (worktree) | `criar-pasta-de-tarefa.sh` |
| Depois de entrar numa pasta de tarefa | `depois-de-entrar-na-pasta-de-tarefa.sh` |
| Remover pasta de tarefa (o gancho remove, sem forçar) | `remover-pasta-de-tarefa.sh` |
| Linha de status | `linha-de-status.sh` |

Basta ligar os momentos que a ferramenta tiver. Resposta de cada
gancho: código de saída 2 é ação barrada, com o motivo na saída de
erro; 0 é seguir.

O momento "a pessoa mandou uma mensagem" só pode receber o que a
pessoa digita: se a ferramenta o chama também pra mensagem automática
(tarefa agendada, assistente em segundo plano, outra sessão) sem dizer
a origem, desligue na ferramenta o que gera essas mensagens -- senão
uma delas libera trava como se fosse da pessoa. Os momentos "depois de
cada ação" e "fim de cada resposta" são onde o módulo confere o que mudou
de verdade; com eles e os vigias do git ligados, as travas valem pra
qualquer forma da ação: ver
[COMO-USAR.md, Pra valer sem brecha](<COMO-USAR.md#pra-valer-sem-brecha-o-que-o-projeto-faz>).

Pros julgamentos (perguntas que só uma IA responde, peça 13), ligue
também, se a ferramenta permitir, um verificador de IA nos momentos de
edição e de fim de resposta, com o texto que esta consulta mostra
(momento `edicao` ou `resposta`), seguido dos dados da ação entre
`<dados>` e `</dados>`:

```
/caminho/do/modulo/scripts/consulta.sh chamada-do-juiz edicao
```

No commit, declare no bloco `chamada` o comando que roda o juiz
(`juiz:`): o vigia do git chama o juiz em todo commit, feito pela IA ou
não, e só em commit de verdade. Um verificador da ferramenta ligado no
commit pode receber comando que não é commit, quando a ferramenta não
consegue analisar o comando; o juiz aprova esse sem julgar.

O formato da
resposta do juiz vem do bloco `chamada` (`saida: julgamento-aprovado`
e `julgamento-bloqueado`).

Cada assistente do módulo só faz o que a lista `pode:`, no topo do
arquivo dele, declara: ler e listar arquivos dentro do projeto, rodar
comandos exatamente na forma listada, chamar outro assistente listado.
O resto o gancho barra, sem exceção, e o motivo diz o que ele pode
fazer. Pra isso, o bloco `chamada` (peça 12) declara `campo:
assistente-nome` (o nome do assistente do módulo que age, o arquivo
dele em `assistentes/` sem `.md`), `acao: listar` (listar arquivos por
nome; ferramenta sem essa ação: os assistentes listam por
`git ls-files`) e, se um assistente chama outro, `acao: chamar` e `campo:
assistente-chamado`. Se a ferramenta não entrega o nome de quem age, o
assistente é reconhecido ao pedir as próprias instruções pela consulta
(precisa do `campo: assistente`). O juiz chamado pelo vigia do git é
reconhecido pela variável `CONFORMIDADE_ASSISTENTE`, que só o módulo
põe; na sessão dele nenhuma frase de liberação vale.

Se a ferramenta só deixa o verificador rodar o que já está aprovado,
declare também `saida: permitir` (o formato de aprovação da
ferramenta, com `$texto`): o gancho aprova exatamente o que a lista
`pode:` do assistente permite. Assim o projeto não autoriza nada com
curinga -- ferramenta em modo automático costuma desligar autorização
de caminho de programa seguido de curinga
(`/caminho/do/modulo/scripts/consulta.sh *`) e de interpretador
(`bash <script> *`).

## 4. Escrever as regras

Acrescente ao arquivo de regras os blocos que quiser: leitura
obrigatória, ordem entre documentos, texto ou ação proibida, branch
protegida, pergunta antes de continuar, julgamento por IA, o
fluxograma que a IA segue caixa a caixa (com script próprio, ligado à
ferramenta como diz a
[peça 17](<COMO-USAR.md#peça-17--fluxograma-caixa-a-caixa>)), e outros.
Sem bloco, nenhuma regra é aplicada. Exemplos simples:
[GUIA-RAPIDO.md](GUIA-RAPIDO.md); sintaxe completa:
[COMO-USAR.md](COMO-USAR.md).

## 5. Assistentes (opcional)

Revisão de PR (e os quatro revisores que ela chama) e fiscal de meio
de tarefa ficam em `assistentes/`, em
texto puro. Registre cada um na ferramenta de IA do projeto com a
instrução "Você é o assistente `<nome>` do módulo de conformidade.
Primeira ação, antes de qualquer outra: rode
`/caminho/do/modulo/scripts/consulta.sh instrucoes <nome>` sozinho, sem
nada antes nem depois, e siga por inteiro o que ele mostrar"
(`<nome>` = arquivo de `assistentes/`, sem `.md`). Valem as mesmas regras e a mesma
autorização da seção 3.

## Quando uma trava barra por engano

Só a pessoa libera, escrevendo na própria mensagem
`AUTORIZO-TRAVA: <motivo>`; a IA nunca escreve essa frase. A frase
libera só a trava que acabou de barrar, só naquela ação, uma vez.
Algumas travas não aceitam liberação. Trava que só a pessoa resolve
para o trabalho até a próxima mensagem dela; a que a IA resolve (ler
antes, rodar a revisão) só pede que ela faça isso -- num padrão do
projeto, declare `resolve=ia` pra ele ser desses. O fluxograma tem as
frases dele, cada uma no começo de uma linha da mensagem:
`AUTORIZO-FLUXO` libera uma ação que ele barrou, e
`AUTORIZO-PULAR-CAIXA: <caixa>` pula uma caixa atual. A IA nunca mexe nas
próprias regras (a pasta do módulo, o arquivo de regras, a ligação no
git e o que o projeto declarar protegido, peça 16) nem pula as
conferências do git: isso é sempre da pessoa. Ver
[FRASES-DE-CONFIRMACAO.md](FRASES-DE-CONFIRMACAO.md).
