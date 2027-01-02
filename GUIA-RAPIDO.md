# Guia rápido — como configurar isto, em palavras simples

Este guia é pra quem nunca mexeu nisso antes — uma pessoa ou um agente
de IA. Sem termo técnico sem explicar, sem pressa. Se você já conhece
o assunto e quer a referência completa (com a sintaxe exata de cada
regra), veja [COMO-USAR.md](COMO-USAR.md) — este guia aqui é só a
porta de entrada.

## O que isto faz, numa frase

Esta ferramenta lê as regras do SEU projeto (escritas num arquivo de
texto comum, tipo um documento de instruções) e passa a travar sozinha
qualquer ação que quebre essas regras — sem precisar de ninguém
lembrando delas toda hora.

## Por que vale a pena configurar

Sem nenhuma configuração, a ferramenta já faz algumas checagens
básicas sozinha. Mas o que ela faz de mais valioso só liga quando você
conta pra ela, por escrito, quais são as regras do seu projeto — por
exemplo: "este arquivo sempre vem antes daquele", "nunca apagar esta
pasta direto", "todo item marcado como resolvido tem que apontar pra
um lugar, não repetir a explicação inteira de novo". Sem essa
conversa, ela não sabe nada disso — e não é ela quem decide o que é
regra: isso é sempre você quem escreve.

## Antes das regras — ligar a ferramenta ao seu projeto

Criar o seu documento de regras, rodar o instalador uma vez e ligar a
sua IA à ferramenta: tudo isso está, em cinco passos curtos, no
[MANUAL.md](MANUAL.md). Este guia continua daí, com um exemplo de cada
tipo de regra.

## Escrever as regras, uma de cada vez

Dentro do seu documento de regras, você acrescenta pedaços de texto
curtos, cada um entre duas linhas marcadoras. A ferramenta lê só o que está entre essas duas linhas.
Abaixo, um exemplo bem simples de cada tipo de regra que ela entende
hoje — pra sintaxe completa e todas as opções, veja
[COMO-USAR.md](COMO-USAR.md).

### 1. Onde fica o seu documento de regras, e como a sua IA conversa com a ferramenta

Já estão no [MANUAL.md](MANUAL.md) (passos 1 e 2) — não precisa
repetir nada aqui.

### 2. "Este tipo de arquivo sempre depende daquele"

Serve pra: dizer que um arquivo não deve ser escrito antes de outro
já existir ou já ter sido lido — por exemplo, um resumo do que vai ser
feito antes do código em si.

```
<!-- conformidade-artefatos-inicio -->
artefato: resumo caminho=projetos/{nome}/resumo.md
artefato: codigo caminho=projetos/{nome}/codigo.md depende-de=resumo
<!-- conformidade-artefatos-fim -->
```

Isso diz: "existe um `resumo.md` e um `codigo.md`, dentro de uma pasta
de projeto; o `codigo.md` depende do `resumo.md` já ter sido lido
antes, nesta conversa."

**E se eu quiser exigir que o arquivo anterior tenha sido de verdade
ESCRITO, não só lido?** Troque `depende-de=` por `depende-de-escrita=`:

```
artefato: codigo caminho=projetos/{nome}/codigo.md depende-de-escrita=resumo
```

Isso diz: "o `codigo.md` só pode ser escrito depois do `resumo.md` ter
sido de fato editado nesta mesma sessão -- só ler ele não basta."

### 3. "Este arquivo só pode apontar pra outro lugar, nunca repetir o conteúdo"

Serve pra: evitar que um arquivo-resumo vire, sem querer, uma cópia
duplicada de uma explicação que já existe em outro lugar.

Acrescente `so-ponteiro=sim` na mesma linha de `artefato:` do passo
anterior:

```
artefato: resumo caminho=projetos/{nome}/resumo.md so-ponteiro=sim
```

### 4. "Este arquivo é sempre o último a ser mexido"

Serve pra: garantir que um arquivo de fechamento (tipo um "pronto,
terminei, olha o resumo final") só é escrito depois de tudo mais.

Acrescente `ultimo-do-escopo=sim` na mesma linha:

```
artefato: fechamento caminho=projetos/{nome}/fechamento.md ultimo-do-escopo=sim
```

### 5. "Este texto (ou esta ação) nunca pode aparecer" (ou "sempre precisa aparecer")

Serve pra: proibir uma palavra ou frase (por exemplo, algo que você
nunca quer ver numa mensagem de salvamento do trabalho), ou exigir
que apareça sempre que outra coisa também aparecer.

```
<!-- conformidade-padroes-inicio -->
padrao: sem-emoji tipo=proibido valor=@emoji superficie=edicao
<!-- conformidade-padroes-fim -->
```

Isso diz: "nunca aceitar um emoji sendo escrito num arquivo".

Pra proibir uma ação da sua IA pelo nome dela (o nome que a sua IA
usa), use `superficie=acao`:

```
padrao: sem-apagar tipo=proibido valor="^apagar_arquivo$" superficie=acao motivo="apagar arquivo é proibido."
```

### 6. "Quando este arquivo muda de um jeito, aquele outro também precisa mudar junto"

Serve pra: lembrar de atualizar um índice geral sempre que algo novo
aparecer, ou de tirar um item de uma lista de pendências quando ele
for resolvido.

```
<!-- conformidade-sincronia-estado-inicio -->
sincronia: quando=resumo toca=indice-geral.md
<!-- conformidade-sincronia-estado-fim -->
```

Isso diz: "se um `resumo.md` novo aparecer (ou sumir), o
`indice-geral.md` também precisa ter sido mexido na mesma sessão".

### 7. "Antes de continuar, pergunte pra pessoa se está tudo certo"

Serve pra: forçar uma pergunta de verdade antes de uma ação que
depende de julgamento, não só de fato — por exemplo, "isso foi uma
escolha real entre alternativas? já tem uma decisão escrita sobre
isso?".

```
<!-- conformidade-portoes-julgamento-inicio -->
portao: decisao gatilho=projetos/{nome}/codigo.md pergunta="Isso foi uma escolha real entre alternativas? Já existe uma decisão escrita cobrindo isso?" confirmacao="decisao conferida, confirmado"
<!-- conformidade-portoes-julgamento-fim -->
```

A pergunta só é liberada quando alguém, de verdade, escrever a frase
exata de `confirmacao=` numa mensagem.

### 8. "Estas branches do git nunca podem ser reescritas ou receber commit direto"

Serve pra: proteger as branches compartilhadas do seu projeto (por
exemplo, a que recebe todo o trabalho novo, e a que vai pra produção)
contra reescrita de histórico ou commit direto, sem passar por
revisão. Vale também pra commit feito direto no terminal, sem IA. O
primeiro commit de um projeto novo, ainda sem nenhum, passa.

```
<!-- conformidade-branches-protegidas-inicio -->
branch-protegida: principal papel=integracao
branch-protegida: estavel papel=estavel
<!-- conformidade-branches-protegidas-fim -->
```

Troque `principal`/`estavel` pelos nomes de verdade das suas branches.
`papel=integracao` é a que recebe todo trabalho novo (ganha a
exigência extra de "sempre revisado antes de entrar"); `papel=estavel`
é a que só recebe dela (ganha a exigência "nunca recebe nada
diretamente"). Pode usar só uma das duas, ou nenhuma.

### 9. "Quando marcar uma pendência como resolvida, ela tem que virar um ponteiro curto"

Serve pra: impedir que, ao marcar algo como "feito" numa lista de
pendências, a pessoa escreva um resumo enorme ali mesmo, em vez de só
apontar pra onde a decisão de verdade foi registrada.

```
<!-- conformidade-pendencias-resolvidas-inicio -->
pendencia-resolvida: tarefas quando=lista-de-pendencias marcador="^- \[x\]"
<!-- conformidade-pendencias-resolvidas-fim -->
```

(`lista-de-pendencias` aqui precisa ser o nome que você deu a esse
arquivo lá na regra 2, acima.)

### 10. "Todo trabalho acontece numa pasta de trabalho separada"

Serve pra: dizer onde as pastas de trabalho nascem, impedir que a IA
escreva arquivo do projeto fora da pasta de trabalho em que está --
nem na pasta principal, nem noutra pasta de trabalho, nem por comando
no terminal; arquivo fora do projeto não conta --, e rodar um comando
de limpeza antes de apagar uma pasta de trabalho. Nada precisa ser
copiado pra dentro de cada pasta de trabalho: a ferramenta lê as suas
regras sempre da pasta principal.

```
<!-- conformidade-worktree-inicio -->
worktree: pasta caminho=tarefas
worktree: obrigatoria caminho="*/tarefas/*"
worktree: antes-de-remover se-existir=app/gradlew comando="./gradlew --stop"
<!-- conformidade-worktree-fim -->
```

### 11. "Lembrar disto em momentos certos"

Serve pra: mostrar um lembrete seu logo depois de a conversa ser
resumida automaticamente, ou depois de juntar trabalho na branch
principal.

```
<!-- conformidade-lembretes-inicio -->
lembrete: compactacao texto="Releia as regras antes de continuar."
lembrete: pos-merge texto="Atualize a pasta principal com git pull."
<!-- conformidade-lembretes-fim -->
```

### 12. "Perguntas que só uma IA sabe responder"

Serve pra: barrar uma edição, um commit ou uma resposta quando a
resposta a uma pergunta sua for "sim" -- por exemplo, tom pessoal num
documento. Quem responde é uma IA seguindo o juiz da ferramenta
(ligado como diz o [MANUAL.md](MANUAL.md)); a pergunta é sua. Pras
perguntas do commit, o próprio git chama o juiz em todo commit, com ou
sem IA, quando o seu documento de regras diz qual comando roda o juiz
(`juiz:`).

```
<!-- conformidade-julgamentos-inicio -->
julgamento: tom-pessoal momento=edicao exceto-caminho="*rascunho.md" pergunta="O texto novo usa tom pessoal?"
<!-- conformidade-julgamentos-fim -->
```

### 13. "Siga este fluxograma, uma caixa de cada vez"

Serve pra: fazer a IA seguir o fluxograma do seu projeto do começo ao
fim. Você escreve as caixas na ordem, e em cada uma diz o que a IA pode
fazer ali e o que precisa acontecer pra ela valer como cumprida. Uma
caixa pode dizer de quais outras ela depende (`depois=`), pra ramos que
correm juntos e depois se juntam. A IA faz o que as caixas já alcançadas
permitem; o resto é
barrado antes de acontecer, e espera você. Se ela acha que uma caixa não
se aplica, ela para e explica o motivo, e você decide: pra pular, escreva
`AUTORIZO-PULAR-CAIXA: <nome da caixa>`. Se ela volta a mexer no que era
de uma caixa que já tinha passado, essa caixa e as seguintes voltam a
valer. E cada resultado aparece na resposta da IA, pra você ver.

Esta regra tem script próprio, que você liga à sua IA em cada momento,
como mostra a
[peça 17 do COMO-USAR.md](<COMO-USAR.md#peça-17--fluxograma-caixa-a-caixa>),
e um bloco próprio no seu documento de regras. As caixas:

```
caixa: desenho faz=ler:**,escrever:docs/desenho.md cumprida=mudou:docs/desenho.md
caixa: codigo faz=escrever:src/**,rodar:"make teste" cumprida=mudou:src/**,rodou:"make teste"
caixa: teste-a-mao pergunta="Você testou à mão e funcionou?"
caixa: commit faz=rodar:"git add ...",commit cumprida=limpo
```

Na caixa `teste-a-mao`, você confirma escrevendo `CONFIRMO-CAIXA:
teste-a-mao`. Pra deixar passar uma ação que o fluxograma barrou, uma vez,
escreva `AUTORIZO-FLUXO: <motivo>`. Cada frase vai no começo de uma linha
da sua mensagem; dá pra escrever várias, uma por linha. O que dá pra pôr
em `faz=` e em `cumprida=`, o script mostra: `fluxograma.sh vocabulario`.
E `fluxograma.sh estado` mostra o fluxograma inteiro, caixa por caixa.

A caixa confere um fato: o arquivo mudou, o comando rodou, você
confirmou. Se os testes rodam de novo depois e falham, a caixa deles volta
a valer. O fluxograma acompanha a tarefa até a última caixa, mesmo depois
de a pasta dela ser removida; e o que chega de outras pessoas pelo remoto
(um `git pull`) não conta como trabalho da tarefa.

## E se eu não quiser configurar nada disso?

Sem problema — fora o bloco `chamada` do [MANUAL.md](MANUAL.md) (sem
ele a ferramenta não sabe conversar com a sua IA, e avisa disso), sem
nenhuma dessas regras escritas, a ferramenta não aplica regra nenhuma:
toda regra vem do que você escrever. Nenhuma regra nova aparece
sozinha; você escolhe quais quer, uma de cada vez, no seu próprio
ritmo.

## Alguma coisa não ficou clara?

Veja a referência completa em [COMO-USAR.md](COMO-USAR.md) — tem a
sintaxe exata de cada regra, com todas as variações. E lembre-se:
nenhuma dessas regras é obrigatória. Comece só pelas que fizerem
sentido pro seu projeto agora.
