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

Lista completa de dados, tipos de ação e saídas:
[COMO-USAR.md, peça 12](<COMO-USAR.md#peça-12--chamada-como-o-projeto-chama-o-módulo>).

## 2. Rodar o instalador, uma vez

Da pasta raiz do projeto:

```
/caminho/do/modulo/scripts/instalar.sh docs/conformidade.md
```

Isso só anota, na configuração do git do projeto, onde está o arquivo
de regras, e liga os vigias do git (conferem commit, envio e rebase,
com ou sem IA).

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
| Remover pasta de tarefa | `remover-pasta-de-tarefa.sh` |
| Linha de status | `linha-de-status.sh` |

Basta ligar os momentos que a ferramenta tiver. Resposta de cada
gancho: código de saída 2 é ação barrada, com o motivo na saída de
erro; 0 é seguir.

Pros julgamentos (perguntas que só uma IA responde, peça 13), ligue
também, se a ferramenta permitir, um verificador de IA nos momentos de
edição, de commit e de fim de resposta, com a instrução "siga por
inteiro `/caminho/do/modulo/assistentes/juiz.md`, momento `edicao`"
(ou `commit`, ou `resposta`), mais os dados da ação. O formato da
resposta do juiz vem do bloco `chamada` (`saida: julgamento-aprovado`
e `julgamento-bloqueado`).

O juiz consulta o módulo por dois scripts,
`/caminho/do/modulo/scripts/consulta.sh` e
`/caminho/do/modulo/scripts/cadeia.sh`, sempre chamados pelo caminho,
sem `bash` na frente. Se a ferramenta só deixa o verificador rodar
comando autorizado de antemão, autorize os dois pelo caminho completo,
com qualquer argumento depois (por exemplo,
`/caminho/do/modulo/scripts/consulta.sh *`) -- nunca na forma
`bash <script> *`: ferramenta que desliga autorização ampla de
interpretador (programa que roda qualquer código, como o `bash`)
desliga essa também, e o juiz fica sem as perguntas que conferem.

## 4. Escrever as regras

Acrescente ao arquivo de regras os blocos que quiser: leitura
obrigatória, ordem entre documentos, texto ou ação proibida, branch
protegida, pergunta antes de continuar, julgamento por IA, e outros.
Sem bloco, nenhuma regra é aplicada. Exemplos simples:
[GUIA-RAPIDO.md](GUIA-RAPIDO.md); sintaxe completa:
[COMO-USAR.md](COMO-USAR.md).

## 5. Assistentes (opcional)

Revisão de PR (e os quatro revisores que ela chama) e fiscal de meio
de tarefa ficam em `assistentes/`, em
texto puro. Registre cada um na ferramenta de IA do projeto com a
instrução "leia por inteiro e siga `/caminho/do/modulo/assistentes/<nome>.md`".
Eles usam os mesmos dois scripts do juiz -- mesma autorização da seção
3.

## Quando uma trava barra por engano

Só a pessoa libera, escrevendo na própria mensagem
`AUTORIZO-TRAVA: <motivo>`; a IA nunca escreve essa frase. Algumas
travas não aceitam liberação. Ver
[FRASES-DE-CONFIRMACAO.md](FRASES-DE-CONFIRMACAO.md).
