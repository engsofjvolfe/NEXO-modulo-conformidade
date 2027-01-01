# Analysis — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Analysis |
| Versão | 0.7.0 |
| Data | 01-01-2027 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Registro datado de como uma investigação foi feita neste módulo — o
> que foi lido, o que foi checado, o raciocínio seguido. Acontece junto
> com `findings.md`, não numa etapa depois — é o relato de como se
> chegou a cada achado. É o único lugar onde narrativa de processo é
> esperada.
>
> Cada entrada segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> âncora explícita, campo `Levou a` com link pro achado gerado (ou
> `ainda sem conclusão`), resumo simples, depois detalhe técnico.

## Índice
- [Investigações](#investigações)
- [Controle de versão](#controle-de-versão)

## Investigações

### 2026-08-29-relatorio-de-outra-sessao-e-reset-da-ficha-no-evento-resume

**Levou a:**
[decisions/0015](<../decisions/0015-sessionstart-nao-reseta-mais-a-ficha-no-evento-resume-e-janela-de-frescor-maior.md>),
[decisions/0016](<../decisions/0016-autorizo-trava-rejeita-reticencias-sem-motivo-real.md>),
[decisions/0017](<../decisions/0017-comandos-git-gh-isentos-da-leitura-manual-obrigatoria.md>),
[findings.md](findings.md).

*Em resumo:* uma sessão anterior relatou, em texto, três suspeitas de
falso bloqueio nos ganchos deste módulo (regra de `develop` disparando
fora de contexto; um gancho reagindo ao texto de um comando em vez de
sua execução real; a frase de confirmação nunca destravando). A
investigação desta rodada não conseguiu reproduzir as duas primeiras
ao vivo, mas reproduziu, ao vivo e por acidente, um problema real e
diferente: o próprio ato de investigar disparou de novo o defeito já
corrigido em 28-08-2026 (`session_start_reset.sh` apagando a ficha fora
de hora) -- prova de que a correção anterior era incompleta.

*Em detalhe técnico:*

1. Relato recebido, em texto, de outra sessão: (a) `pre_git_rules.sh`
   bloqueou um commit legítimo, numa worktree de tarefa, achando que a
   branch ativa era `develop` -- a outra sessão já tinha confirmado
   manualmente, com `git branch --show-current`, que a branch real
   era outra; causa exata não encontrada por ela; (b) um comando de
   diagnóstico sem nenhum `git commit` de verdade disparou
   `pre_commit_hygiene.sh` mesmo assim; (c) a frase de confirmação
   "commit revisado, confirmado" não destravou em três tentativas
   seguidas, só `AUTORIZO-TRAVA` resolveu.
2. Sobre (b): lendo o código atual de `pre_commit_hygiene.sh`, o
   auto-portão que intercepta exatamente esse caso já existe
   ([decisions/0011](<../decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md>),
   28-08-2026) -- o relato da outra sessão provavelmente aconteceu
   antes dessa correção estar em vigor, ou numa execução em que o
   filtro `if` do Claude Code falhou aberto por outro motivo (mesma
   armadilha já documentada em
   [pitfalls.md](<pitfalls.md#2026-08-28-filtro-if-falha-aberto-em-comando-nao-parseavel>)).
   Sem evidência nova pra investigar mais fundo agora; nenhuma mudança
   de código feita neste ponto nesta rodada.
3. Sobre (a): sem reprodução ao vivo possível nesta rodada (a sessão
   estava, neste momento, na pasta principal, não numa worktree de
   tarefa, até o passo 6 abaixo) -- fica registrado como pendência,
   a testar de verdade no momento real de commitar o trabalho desta
   própria rodada (ver tasks.md).
4. Ao tentar ler os seis documentos manuais obrigatórios (primeiro
   passo desta sessão, exigido pelo `CLAUDE.md`), o gancho
   `pre_mandatory_reading_guard.sh` bloqueou `EnterWorktree` alegando
   que o primeiro documento não tinha sido lido -- mesmo os seis
   tendo acabado de ser lidos por completo, com conteúdo retornado.
   Confirmado, por leitura repetida do mesmo documento, que o
   problema não era esquecimento: o bloqueio persistia mesmo
   imediatamente depois de reler.
5. Inspeção direta do estado gravado em disco
   (`.claude/hooks/state/synthesis.json`, `read-log.txt`, e a pasta
   `arquivo/` de diários arquivados) confirmou a causa: um arquivo
   arquivado, `arquivo/20260829T184953Z-read-log.txt`, contém as seis
   leituras (18:46:09 a 18:46:13) que tinham acabado de acontecer --
   arquivadas (ou seja, apagadas do registro ativo) três minutos
   depois, às 18:49:53, por `session_start_reset.sh`. Isso só acontece
   quando o evento `SessionStart` dispara de novo com o `matcher`
   `startup`, `resume` ou `clear` -- e nenhum desses três foi uma ação
   deliberada, nem minha nem de quem conduz a sessão, no meio desta
   conversa.
6. Consulta direta à documentação oficial do Claude Code
   (`code.claude.com/docs/en/hooks`, via ferramenta de busca na
   internet) sobre o significado exato de cada valor de `matcher` do
   evento `SessionStart`: `resume` é descrito como disparando só
   quando alguém pede explicitamente pra retomar uma sessão salva
   (`--resume`/`--continue`), não sozinho no meio de uma sessão em
   andamento -- ao contrário do que a pasta `arquivo/` mostrou
   acontecendo de verdade, várias vezes, só nas últimas horas do dia
   29-08-2026. A documentação consultada cobre a ferramenta de linha
   de comando; este ambiente específico (extensão de VSCode, via
   Claude Agent SDK) tem seu próprio ciclo de vida de sessão, que pode
   recarregar/reconectar o processo por trás das cenas de um jeito que
   a documentação genérica não cobre em detalhe -- a evidência ao vivo
   (arquivo arquivado, com hora exata, e uma repetição do conteúdo
   completo do `CLAUDE.md` reaparecendo no meio da conversa, no mesmo
   formato de início de sessão) pesa mais, aqui, que a suposição de
   que "resume" só é manual.
7. Pedido explícito de quem conduz a sessão: manter a exigência de
   leitura obrigatória (não removê-la), mas alongar bastante a janela
   de validade dela, pra aguentar uma sessão longa sem expirar à toa;
   e, à parte, remover a exigência de leitura prévia especificamente
   nos comandos de `git`/`gh` (commit, push, pull, abrir PR, etc.) --
   com a ressalva de que qualquer liberação de bloqueio, fora dessa
   isenção permanente e já decidida em texto, continua exigindo
   `AUTORIZO-TRAVA` digitado pela própria pessoa, nunca decidido
   sozinho.
8. Enquanto testava a isenção de `git`/`gh` isoladamente (JSON de
   entrada fabricado, numa pasta de rascunho), o primeiro teste
   passou batido -- investigação revelou que a variável usada pra
   guardar o comando (`BASH_COMMAND`) tem o mesmo nome de uma variável
   especial do próprio Bash, atualizada sozinha a cada comando
   executado, que sobrescrevia o valor antes do `grep` seguinte rodar.
   Corrigido renomeando pra `COMMAND` (mesmo nome já usado nos outros
   dois ganchos de git deste módulo).
9. Enquanto testava a correção do `AUTORIZO-TRAVA` (item 7), uma
   primeira tentativa (exigir 4 letras em qualquer lugar do texto
   capturado) não bastou -- teste isolado confirmou que o resto da
   frase, contando a história de outra sessão, quase sempre tem letras
   de sobra, então quase nunca rejeitava nada de verdade. Corrigida
   pra checar só o início do texto capturado (reticências logo depois
   de "AUTORIZO-TRAVA:", antes de qualquer letra), mesmo princípio já
   usado pro placeholder `<motivo>`. As duas regressões conhecidas
   (placeholder `<motivo>`; motivo real começando com `<`, do achado de
   28-08-2026) testadas de novo depois da correção, sem quebrar.
10. Uma tentativa de editar `.claude/settings.json` (separar o evento
    `resume` do script que apaga a ficha) foi bloqueada por uma camada
    de segurança do próprio Claude Code (classificador de "modo
    automático"), que identificou a mudança como automodificação do
    próprio mecanismo de supervisão e pediu confirmação explícita de
    quem conduz a sessão antes de prosseguir -- pergunta feita, resposta
    ainda pendente no momento em que esta entrada foi escrita.

### 2026-08-27-cobertura-do-sistema-de-ganchos-contra-o-claude-md

**Levou a:**
[decisions/0001](<../decisions/0001-cobertura-do-gancho-de-leitura-obrigatoria.md>),
[decisions/0002](<../decisions/0002-comparacao-de-caminho-ignora-maiuscula-e-minuscula.md>),
[decisions/0003](<../decisions/0003-deteccao-de-esquema-embutido-em-documento.md>),
[decisions/0004](<../decisions/0004-checagem-de-instrucoes-do-usuario-no-gancho-de-stop-existente.md>),
[findings.md](findings.md),
[pitfalls.md](pitfalls.md).

*Em resumo:* uma sessão que começou investigando o estado de uma
worktree acabou revelando que a leitura manual obrigatória do
`CLAUDE.md` tinha sido pulada antes de qualquer outra ação -- gatilho
pra checar se o próprio sistema de ganchos deveria ter impedido isso.
Não deveria: o gancho existente só cobre "antes de código", não "antes
de qualquer outra coisa" (texto literal do `CLAUDE.md`). Investigação
ampliada, a pedido direto, pra cobrir o sistema inteiro: reler cada
gancho já existente (pra não duplicar nada), pesquisar a documentação
oficial do Claude Code sobre a sintaxe de `matcher`, e fechar as
lacunas encontradas.

*Em detalhe técnico:*

1. Sessão pedia "investigar o estado da worktree aberta" -- antes de
   qualquer investigação, os seis documentos de leitura manual
   obrigatória (cascata VMODEL + `prompt model.txt`) deveriam ter sido
   lidos; não foram. Apontado diretamente.
2. Os seis documentos lidos por completo. Pergunta seguinte, direta:
   por que nenhum gancho bloqueou a investigação antes dessa leitura?
3. Leitura completa de `MANUAL.md` e de todo script em
   `.claude/hooks/` (nove scripts + `lib/common.sh`), confirmando que
   nenhum duplicava o que seria escrito -- só depois disso, qualquer
   edição.
4. Achado: `first_unread_mandatory_doc` (a função que checa os seis
   documentos) só era chamada dentro de `pre_edit_safety.sh` (antes de
   escrever/editar) e `pre_commit_hygiene.sh` (antes do commit) --
   nunca antes de `Bash`, `Read` avulso, `Grep`, `Glob`, ou qualquer
   outra ferramenta de investigação.
5. Pesquisa direta na documentação oficial do Claude Code (não por
   suposição) sobre o campo `matcher` de um gancho `PreToolUse`:
   confirmado que `"*"`/vazio/omitido cobre toda ferramenta, que
   `tool_name` sempre chega no JSON de entrada independente do
   matcher, que múltiplos ganchos coexistem no mesmo evento, e que não
   existe sintaxe de negação (`"todas menos X"`) -- a forma correta é
   matcher amplo + filtro dentro do próprio script, o mesmo padrão que
   os ganchos já existentes deste projeto já usavam.
6. Gancho novo (`pre_mandatory_reading_guard.sh`) desenhado e escrito
   com essa base -- ver decisions/0001.
7. Durante essa varredura, três lacunas a mais encontradas por leitura
   direta: bug de comparação de caminho maiúscula/minúscula em
   `stop_fact_check.sh` (achado ao ver, na própria resposta do gancho,
   a pasta principal listada por engano como "worktree esquecida");
   checagem de esquema puro nunca cobrindo esquema embutido em
   documento fora de `schemas/*.json` (achado relendo a regra geral do
   `CLAUDE.md` contra o código real da checagem); e nenhum mecanismo
   conferindo se instrução do usuário, dada numa tarefa detalhada,
   ficou sem atender (pedido direto). As três viraram decisions/0002,
   0003 e 0004.
8. Tentativa de testar os ganchos simulando uma chamada de ferramenta
   (JSON fabricado, imitando `PreToolUse`) foi barrada por uma camada
   de supervisão própria desta sessão, tratando esse tipo de simulação
   como caso que merece mais cautela. Ajuste de método: testar a
   lógica interna direto (funções de `lib/common.sh`, chamadas de
   dentro de uma pasta de rascunho isolada, sem simular entrada de
   ferramenta) -- resultado em `findings.md`. Confirmação de ponta a
   ponta, com o gancho de verdade bloqueando uma chamada real, não foi
   possível dentro da mesma sessão -- ver pitfalls.md.
9. Pergunta levantada, no meio do trabalho: onde esse sistema deveria
   morar na documentação do projeto? Não havia módulo formal em
   `modulos/` pra ele -- só `MANUAL.md`, solto na raiz, sem
   `decisions/`, `tasks.md` ou `findings.md` próprios. Três caminhos
   apresentados; escolhido formalizar como módulo (`modulos/conformidade/`),
   com `MANUAL.md` continuando como fonte normativa (mesmo papel que a
   cascata VMODEL cumpre pro módulo `motor`), e as quatro decisões
   acima registradas retroativamente como as primeiras ADRs do módulo
   novo.

### 2026-08-28-falha-aberta-do-filtro-if-e-ganchos-que-nunca-parecem-rodar

**Levou a:**
[decisions/0011](<../decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md>),
[findings.md](findings.md),
[pitfalls.md](pitfalls.md).

*Em resumo:* testando a checagem de emoji recém-movida pro momento da
edição, um comando de teste (sem nenhum "git commit") disparou o
bloqueio de emoji de `pre_commit_hygiene.sh` -- gancho que só deveria
rodar em `git commit`. Investigação disso revelou um mecanismo real,
oficial, e corrigível (a falha aberta do filtro `if`), e separou dele
uma segunda observação, mais incerta, sobre ganchos que parecem nunca
executar de verdade nesta sessão.

*Em detalhe técnico:*

1. Reprodução isolada, fora do fluxo real de um gancho: um comando
   Bash trivial, de uma linha, sem emoji e sem `git commit`, não
   disparou nada -- comportamento correto. O mesmo comando com um
   emoji, ainda sem `git commit`, também não disparou nada quando
   testado como comando trivial de uma linha. Só um comando composto,
   de múltiplas linhas, com aspas aninhadas (construindo um JSON de
   teste), disparou o bloqueio de `pre_commit_hygiene.sh` de forma
   repetível.
2. Consulta direta à documentação oficial
   (`code.claude.com/docs/en/hooks`) sobre o campo `if`: confirma que
   ele usa a mesma sintaxe de regra de permissão, e que "the filter
   also fails open, running your hook regardless of pattern, when the
   Bash command can't be parsed" -- exatamente o padrão reproduzido no
   passo 1 (comando composto, aspas aninhadas, difícil de parsear).
3. Corrigido via [decisions/0011](<../decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md>):
   auto-portão dentro do próprio script/prompt de cada gancho que usa
   `if` sobre o matcher `Bash`, checando o padrão de novo, sem
   depender só do `if`.
4. Tentativa de confirmar a correção ao vivo (mesmo comando de teste,
   depois da correção salva em disco) reproduziu o mesmo bloqueio,
   com a mesma mensagem exata de antes da correção -- o que não bate
   com "o `if` falhou aberto e o script rodou até o fim", porque o
   script corrigido deveria ter saído mais cedo. Teste decisivo: um
   marcador de diagnóstico (uma linha `echo` gravando num arquivo de
   log, sem bloquear nada) foi acrescentado no topo de
   `pre_commit_hygiene.sh`, e removido depois. Nenhuma chamada de
   ferramenta durante essa checagem -- nem as que supostamente
   dispararam o bloqueio -- deixou esse marcador no arquivo de log.
5. Checagem adicional: `edit-order.log`, escrito por
   `post_edit_track.sh` (gancho `PostToolUse`, matcher `Write|Edit`,
   sem `if` nenhum -- não sujeito à falha do passo 2) a cada edição
   real, não existe em disco, apesar de dezenas de edições reais nesta
   mesma sessão.
6. Conclusão possível, mas não certeza: os dois achados acima (nenhum
   marcador de diagnóstico gravado, `edit-order.log` nunca criado)
   sugerem que os ganchos configurados em `settings.json` podem não
   ter rodado de verdade em nenhum momento desta sessão -- reforçando,
   com uma evidência mais direta, a armadilha já registrada em
   [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)
   (configuração de gancho não recarrega na mesma sessão que a edita).
   As mensagens de bloqueio recebidas ao vivo durante esta sessão
   (formato "PreToolUse:Bash hook error: [...]", e também "Agent hook
   condition was not met: ...") não puderam, portanto, ser atribuídas
   com certeza aos scripts reais deste módulo -- podem vir de uma
   camada de segurança separada (o classificador do "Auto Mode",
   mencionado em erro à parte nesta mesma sessão: "claude-sonnet-5 is
   temporarily unavailable, so auto mode cannot determine the
   safety..."), que aparenta ler o conteúdo dos scripts de gancho (as
   mensagens citam texto real de `block()`) sem necessariamente
   executá-los. Sem fonte oficial que confirme isso por escrito --
   registrado só pela observação direta, ao vivo, nesta sessão, com a
   incerteza explícita. Não muda a correção do item 3 (o auto-portão é
   correto e vale independente da causa exata do sintoma que motivou
   procurá-lo), só a certeza sobre O QUE, exatamente, bloqueou os
   comandos de teste vistos ao vivo nesta sessão.

### 2026-08-29-varredura-de-documentos-sem-tabela-de-cabecalho-com-versao

**Levou a:**
[decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>),
[findings.md](findings.md).

*Em resumo:* depois de corrigir o ponto cego de `scripts/hooks/pre-commit`
achado em `MANUAL.md`, checado se algum outro documento do projeto
tinha o mesmo problema -- pedido direto de quem conduz a sessão.

*Em detalhe técnico:* busca por `## Controle de versão` no projeto
inteiro (`*.md`) devolveu 29 documentos. Busca seguinte, por
`\| Versão \|` nos mesmos arquivos, bateu nos 29 -- resultado esperado
e inútil por si só, já que essa string aparece igual na linha de
| 0.1.0 | 27-08-2026 | Criação inicial -- uma investigação registrada. | Criação inicial do módulo |
| 0.2.0 | 28-08-2026 | Investigação nova registrada (falha aberta do filtro `if`, e observação separada sobre ganchos que parecem nunca rodar nesta sessão). | Teste isolado das checagens de emoji/esquema/licença/antes-e-depois movidas pro momento da edição |
| 0.3.0 | 29-08-2026 | Investigação nova registrada (relato de outra sessão sobre falsos bloqueios; reprodução ao vivo do reset indevido da ficha no evento `resume`, com evidência em disco; correção da leitura obrigatória e do `AUTORIZO-TRAVA`; isenção de comandos `git`/`gh`). | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.4.0 | 29-08-2026 | Investigação nova registrada (varredura dos 29 documentos do projeto com tabela "Controle de versão", pra achar quais dependiam do mesmo ponto cego do `pre-commit` achado em `MANUAL.md`). | Resolução de [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) |
| 0.5.0 | 21-12-2026 | Investigação nova registrada (dois alarmes falsos vistos ao vivo; trava de versão contra a regra da mesma tarefa; base e alcance dos revisores; cópias do módulo no projeto de origem). | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) |

título da própria tabela de changelog (`| Versão | Data | Alteração |
Origem da alteração |`), presente em todo documento com essa tabela,
tenha ele tabela de cabeçalho ou não. Distinção real feita por leitura
direta de cada candidato restante depois de descartar os já conhecidos
pelo padrão do molde (`modulos/_template/`): documento nascido desse
molde, e todo documento da cascata VMODEL, tem uma tabela de
cabeçalho própria ("Campo | Valor") com uma linha de dois campos
`| Versão | X.Y.Z |` -- essa linha muda de valor a cada subida de
versão, e por isso já era detectada pela condição original do gancho.
Só `MANUAL.md` (sem tabela de cabeçalho nenhuma) e
`FRASES-DE-CONFIRMACAO.md` (tabela de cabeçalho existe, mas só com a
linha de Licença, sem campo "Versão") dependiam exclusivamente da
tabela de changelog -- os dois já cobertos pela correção de
[decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>).

### 2026-12-21-dois-alarmes-falsos-e-a-trava-de-versao-da-mesma-tarefa

**Levou a:**
[findings.md](<findings.md#2026-12-21-trava-de-git-e-de-pr-liam-o-comando-inteiro-como-um-texto-so>),
[findings.md](<findings.md#2026-12-21-entrega-com-repositorio-limpo-disparava-por-palavra-comum>),
[findings.md](<findings.md#2026-12-21-trava-de-versao-exigia-versao-nova-dentro-da-mesma-tarefa>),
[findings.md](<findings.md#2026-12-21-revisores-usavam-a-branch-padrao-do-remoto-como-base>),
[findings.md](<findings.md#2026-12-21-copias-do-modulo-dentro-do-projeto-de-origem-e-revisores-ausentes>).

*Em resumo:* conferência dos dois alarmes falsos vistos ao vivo numa
sessão do projeto de origem, em 21-12-2026, seguida da conferência da
trava de versão e dos revisores, que tocam o mesmo fluxo de entrega.

*Em detalhe técnico:* o primeiro alarme foi localizado no registro da
própria sessão (transcrição do projeto de origem): a mensagem do
gancho do evento `Stop` veio logo depois de uma resposta que usava
"pronto" só no trecho "já chega pronto pra ele". Essa resposta foi
extraída do registro e passada, isolada, pela checagem atual
(`padrao_checar` com a declaração do projeto e a pasta principal como
`CONVENCAO_CWD`) -- continua barrando; uma frase negativa ("Isso não
está concluído ainda") também. O histórico de
`stop_fact_check.sh` mostra a mesma lista de palavras desde
18-12-2026, transferida sem mudança pra declaração do projeto. O
segundo alarme foi repetido isolado: a expressão de `IS_REWRITE`
aplicada ao comando barrado devolve só o trecho ` -f ` de `test -f`.
Ao testar a correção pelo despachante inteiro, um terceiro caso do
mesmo tipo apareceu na seção 3c (`echo "gh pr create"` tratado como
abertura de PR). A trava de versão foi lida depois que a regra do
projeto de origem (mesma tarefa não sobe versão nem leva tom de
correção) foi confrontada com `scripts/hooks/pre-commit`: a comparação
com `HEAD` exige o contrário. Os revisores foram lidos porque a ordem
da tarefa passa a ter revisão antes do commit; o valor de
`origin/HEAD` foi conferido direto no projeto de origem. Por último,
cada arquivo da raiz do projeto de origem listado no bloco de
ferramentas internas do `.gitignore` dele foi comparado, byte a byte,
com o arquivo de mesmo nome no módulo, e as pastas de assistentes e de
comandos foram procuradas no projeto e na configuração do usuário.

### 2026-12-31-lista-de-suspeitas-vinda-de-uma-sessao-do-projeto-de-origem

**Levou a:**
[findings.md](<findings.md#2026-12-31-mensagem-que-nao-e-da-pessoa-contava-como-da-pessoa>),
[findings.md](<findings.md#2026-12-31-conferencias-do-git-puladas-por-abreviacao-config-env-ou-apelido>),
[findings.md](<findings.md#2026-12-31-reescrita-de-branch-protegida-passava-por-reset-ou-pelo-nome>),
[findings.md](<findings.md#2026-12-31-conteudo-do-commit-so-conferido-no-comando-que-a-ia-escreve>),
[findings.md](<findings.md#2026-12-31-pasta-atual-numa-subpasta-desligava-as-regras-de-documento>),
[findings.md](<findings.md#2026-12-31-remover-pasta-de-tarefa-nao-removia>),
e os outros achados de 31-12-2026 em [findings.md](findings.md).

*Em resumo:* uma sessão do projeto de origem, só lendo o código, levantou
cinco grupos de suspeitas sobre o módulo; cada uma foi procurada no
histórico e nas decisões, reproduzida num projeto de teste descartável e
classificada.

*Em detalhe técnico:* o histórico do git (todas as branches, por texto
das formas suspeitas) e as decisões mostraram duas já registradas como
fora de alcance -- `git -C <pasta> commit` do lado da IA
([decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>))
e `git push origin +<branch>`
([decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>));
nenhuma das outras tinha sido tratada antes. Cada suspeita virou um
caso no projeto de teste, com uma ferramenta inventada, comparado a um
caso de controle; as formas do git que pareciam pular os vigias foram
rodadas num repositório com um vigia que sempre recusa, pra separar o
que o git aceita do que ele recusa sozinho (`--no-ver`, ambíguo). O que
dependia da ferramenta de IA (origem da mensagem, remoção da pasta de
tarefa, ação de listar) foi conferido na documentação oficial dela, e o
registro local da conversa mostrou que ela marca a origem de cada
mensagem, num formato interno. O corpo que o script de proteção de
branch mandaria ao GitHub foi montado pelo próprio gh contra uma porta
local fechada. Descartadas: edição que só apaga texto de um documento
imutável (a superfície `edicao` confere o texto novo, por desenho, e o
caminho protegido da peça 16 barra também quem só apaga); atribuição de
variável antes do comando (`VAR=x git ...` já era lida). Pra cada
conferência, a pergunta foi se ela dá a mesma resposta pra qualquer forma
da ação: o que deixa marca na máquina foi pro vigia do git ou pro efeito
da ação; o que não deixa (pular os vigias, abrir PR, mesclar sem PR, a
origem de uma mensagem) ficou como o que o projeto configura.

### 2027-01-01-pesquisa-para-a-peca-do-fluxograma

**Levou a:**
[decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>).

*Em resumo:* antes de desenhar a peça que conduz a IA por um fluxograma
declarado pelo projeto, cada requisito virou uma pergunta, e cada
pergunta foi levada a sistemas que já resolvem o mesmo problema fora
deste módulo: descrição de processo por etapa com critério de saída,
portões de decisão entre etapas, aprovação obrigatória numa esteira de
entrega, checagem exigida pelo nome, modelo de processo com desvio e
retrabalho, lista de verificação com pausa, item "não se aplica" em
controle de qualidade e ambientes que conduzem um agente de IA por
estados. Depois, o módulo foi lido pra saber se alguma peça já faz isso.

*Em detalhe técnico:*

1. Requisitos de partida: (R1) o projeto declara o fluxograma, e a IA o
   segue do começo ao fim; (R2) cada caixa é um portão -- a IA só segue
   com a condição da caixa cumprida, e nenhuma se pula; (R3) caixa que a
   IA acha que não se aplica: ela é barrada e explica o motivo, e só a
   pessoa autoriza passar; (R4) a pessoa vê o resultado de cada portão;
   (R5) serve a qualquer fluxograma, de qualquer projeto, com qualquer
   ferramenta de IA; (R6) voltar a uma caixa anterior reabre as
   seguintes, inclusive as puladas; (R7) o que está fora do fluxo, seja
   qual for a ação, é barrado antes e espera a pessoa; (R8) o vocabulário
   da peça cresce com unidades novas; (R9) a peça tem entrada, estado,
   regras e frases próprios.
2. Quando uma etapa termina. No modelo ETVX (entrada, tarefa, validação,
   saída -- Radice, 1985; base das descrições de processo do CMMI e da
   IEEE 1028), cada etapa declara critério de entrada e de saída, e uma
   etapa só começa quando a anterior sai; é o critério de saída
   explícito que impede declarar pronto "porque o calendário diz"
   ([descrição do ETVX](https://msdbok.github.io/content/proc/basics/etvx.html)).
   Nos ambientes que conduzem um agente de IA por uma máquina de
   estados, a passagem de um estado pro seguinte acontece só quando uma
   condição de guarda passa (teste verde, aprovação humana, saída
   validada), e a instrução "confira o próprio trabalho" escrita pro
   agente não conta como guarda. Conclusão: a condição de uma caixa é um
   fato conferido por fora da IA, ou a palavra da pessoa -- nunca a
   palavra da IA de que terminou.
3. O que a IA pode fazer em cada etapa. Nesses mesmos ambientes, só as
   ações do estado atual ficam ao alcance do agente, e a ação fora de
   ordem é recusada antes de rodar, pelo ambiente, não pela instrução;
   numa esteira de entrega, o trabalho que depende de uma etapa espera por
   ela (`needs:`), e o que pede aprovação fica parado até a aprovação
   ([ambientes com revisor obrigatório](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments)).
   Conclusão (R7): em cada caixa, a IA só faz o que a caixa declara, e o
   resto é barrado antes. O texto de um comando não mostra tudo o que ele
   faz ([decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)):
   o que um comando permitido muda sem aparecer no texto é visto logo
   depois, pelo efeito.
4. Como o vocabulário cresce sem mudar o portão. Na proteção de branch, o
   merge exige checagens pelo nome; qualquer sistema que publica uma
   checagem com aquele nome a cumpre, a proteção não sabe o que cada
   checagem faz, e checagem nova entra só pelo nome
   ([proteção de branch](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/managing-a-branch-protection-rule)).
   Conclusão (R8): cada ação e cada verificação da peça é uma unidade que
   se descreve sozinha; a lista sai das próprias unidades, nunca escrita à
   mão na documentação.
5. Caixa que não se aplica. A ISO 9001:2015 (4.3) aceita requisito não
   aplicável só com justificativa mantida por escrito; em laboratório,
   desvio de plano é documentado, justificado, revisado e aprovado; um
   pedido de desvio é autorização escrita e prévia pra um caso
   ([pedido de desvio](https://en.wikipedia.org/wiki/Request_for_waiver)).
   No Stage-Gate, quem decide no portão é quem responde por ele, com o
   motivo registrado
   ([Stage-Gate](https://www.stage-gate.com/about/stage-gate-innovation-performance-framework/discovery-to-launch-process/)),
   e numa esteira de entrega quem dispara o trabalho pode ser impedido
   de aprovar a si mesmo. Conclusão: quem alega que a caixa não se
   aplica (a IA) não decide; a pessoa decide, e a decisão fica
   registrada.
6. Desvio declarado no próprio fluxograma. No BPMN 2.0, o desvio
   exclusivo escolhe o caminho por uma condição sobre um dado
   ([BPMN](https://www.omg.org/bpmn/)); numa esteira de entrega, etapa
   com condição que não vale aparece como pulada; o desvio paralelo do
   BPMN abre ramos que correm juntos, e a junção espera todos. Conclusão:
   aqui toda caixa que não se aplica passa pela pessoa (R3, R7) -- o
   fluxograma não tem desvio sem ela, nem desvio escolhido pela IA --, e
   ramos que se separam e se juntam são declarados pelo projeto: cada
   caixa diz de quais depende.
7. Voltar atrás e prova velha. O BPMN desenha o retrabalho como um laço
   de volta a uma tarefa anterior, que passa de novo pelas seguintes; o
   Stage-Gate tem a decisão de refazer e apresentar de novo. Na proteção
   de branch, a aprovação de um PR cai quando o código muda depois dela --
   inclusive quando só a base muda --, porque deixou de corresponder ao
   código; a checagem obrigatória vale pro commit em que rodou. Conclusão:
   mudar o que é de uma caixa reabre ela e todas as seguintes, e cai
   também o que foi dado antes (confirmação, pulo autorizado -- R6);
   comando de checagem só conta quando roda na vez da caixa; história da
   branch reescrita recomeça o fluxograma.
8. Como a pessoa vê o resultado. No checklist cirúrgico da OMS, as
   pausas ficam em pontos fixos do trabalho, e um coordenador lê cada
   item em voz alta e segura a equipe até ele ser tratado -- o resultado
   é ouvido por todos, na hora. No Stage-Gate, cada decisão é
   registrada com o motivo; na máquina de estados, o histórico guardado
   vira trilha de auditoria; numa esteira de entrega, cada etapa mostra o
   próprio estado (passou, falhou, esperando, pulada). Conclusão: o
   resultado aparece na própria conversa, onde a pessoa lê -- a resposta
   da IA traz o texto que a peça dá --, com o registro consultável caixa
   por caixa e a caixa atual na linha de status; quem decide se a saída
   do script aparece pra pessoa é a ferramenta.
9. Onde guardar o progresso. A máquina de estados guarda o estado depois
   de cada passagem; a aprovação de PR fica presa à branch e ao código
   dela. Conclusão: progresso pela branch, não pela sessão -- um resumo da
   conversa ou uma sessão nova continuam de onde parou --, com o ponto de
   partida guardado pela própria peça.
10. O módulo. As peças que ordenam documentos o fazem aos pares, dentro
   de uma sessão; a sequência inteira, o progresso de uma tarefa, a
   decisão da pessoa sobre a etapa que não se aplica e o resultado de
   cada etapa mostrado à pessoa ficam com a peça nova (R9).

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 27-08-2026 | Criação inicial -- uma investigação registrada. | Criação inicial do módulo |
| 0.2.0 | 28-08-2026 | Investigação nova registrada (falha aberta do filtro `if`, e observação separada sobre ganchos que parecem nunca rodar nesta sessão). | Teste isolado das checagens de emoji/esquema/licença/antes-e-depois movidas pro momento da edição |
| 0.3.0 | 29-08-2026 | Investigação nova registrada (relato de outra sessão sobre falsos bloqueios; reprodução ao vivo do reset indevido da ficha no evento `resume`, com evidência em disco; correção da leitura obrigatória e do `AUTORIZO-TRAVA`; isenção de comandos `git`/`gh`). | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.4.0 | 29-08-2026 | Investigação nova registrada (varredura dos 29 documentos do projeto com tabela "Controle de versão", pra achar quais dependiam do mesmo ponto cego do `pre-commit` achado em `MANUAL.md`). | Resolução de [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) |
| 0.5.0 | 21-12-2026 | Investigação nova registrada (dois alarmes falsos vistos ao vivo; trava de versão contra a regra da mesma tarefa; base e alcance dos revisores; cópias do módulo no projeto de origem). | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>) |
| 0.6.0 | 31-12-2026 | Investigação nova registrada (lista de suspeitas vinda de uma sessão do projeto de origem: histórico, reprodução, documentação da ferramenta, classificação). | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
| 0.7.0 | 01-01-2027 | Investigação nova registrada (pesquisa pra peça do fluxograma: cada requisito levado a sistemas que já resolvem o mesmo problema, depois às peças do módulo). | Resolução de [decisions/0091](<../decisions/0091-fluxograma-conduz-a-ia-caixa-a-caixa.md>) |
