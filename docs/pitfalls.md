# Pitfalls — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Pitfalls |
| Versão | 0.11.0 |
| Data | 31-12-2026 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Comportamento não óbvio de ferramenta/mecanismo usado só neste módulo
> — pra não redescobrir o mesmo problema depois. Registrado conforme
> aparece, tipicamente durante a implementação (quando o código encontra
> o comportamento real de ferramenta/ambiente). Raramente muda; se mudar
> (versão nova de dependência, por exemplo), mesma regra de
> `findings.md`: entrada nova, não reescrita.
>
> Cada entrada segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> âncora explícita, resumo simples, depois detalhe técnico.

## Índice
- [Armadilhas](#armadilhas)
- [Controle de versão](#controle-de-versão)

## Armadilhas

### 2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao

*Em resumo:* uma correção salva em disco, dentro de um script de
gancho, não passa a valer imediatamente pra sessão que está com esse
arquivo aberto -- a configuração de ganchos (`settings.json` e o
conteúdo dos scripts que ela liga) parece ser carregada uma vez, no
início da sessão, não recarregada a cada chamada de ferramenta.

*Em detalhe técnico:* depois de corrigir `stop_fact_check.sh` (ver
[decisions/0002](<../decisions/0002-comparacao-de-caminho-ignora-maiuscula-e-minuscula.md>))
numa worktree criada no meio da sessão, o aviso de "worktree já
mesclada" continuou aparecendo pra pasta principal no formato antigo
(sem a correção), em respostas seguintes da mesma sessão -- mesmo com
o arquivo corrigido já salvo em disco, no caminho que
`${CLAUDE_PROJECT_DIR}` deveria apontar. Consequência prática:
qualquer mudança em `.claude/hooks/`/`settings.json` só é confirmável
de ponta a ponta numa sessão nova, começada depois da mudança já estar
no lugar onde essa sessão nova vai rodar (por exemplo, depois do merge
em `develop`) -- nunca na mesma sessão que fez a mudança. Nenhuma fonte
oficial consultada confirma esse comportamento por escrito -- registrado
aqui só pela observação direta, ao vivo, nesta sessão.

### 2026-08-28-filtro-if-falha-aberto-em-comando-nao-parseavel

*Em resumo:* o campo `if` de um gancho `PreToolUse`/`PostToolUse`
sobre o matcher `Bash` (ex.: `"if": "Bash(git commit *)"`) não
restringe com garantia quando o comando é composto, com aspas
aninhadas ou heredoc -- nesses casos, documentação oficial confirma
que o filtro roda o gancho mesmo sem o padrão bater ("fails open").
Um teste envolvendo JSON fabricado com aspas aninhadas (padrão comum
ao testar os próprios ganchos deste módulo) é exatamente o tipo de
comando que dispara essa falha.

*Em detalhe técnico:* fonte oficial,
`code.claude.com/docs/en/hooks`: "the filter also fails open, running
your hook regardless of pattern, when the Bash command can't be
parsed". Mitigação adotada:
[decisions/0011](<../decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md>)
-- cada gancho que depende de `if` sobre `Bash` confirma o próprio
padrão de novo, no início do script/prompt, sem depender só do `if`.

### 2026-08-28-mensagem-de-bloqueio-ao-vivo-nao-prova-execucao-real-do-gancho

*Em resumo:* uma mensagem de bloqueio recebida ao vivo, durante uma
chamada de ferramenta (formato "PreToolUse:Bash hook error: [...]" ou
"Agent hook condition was not met: ..."), mesmo citando o caminho de
um script real e um texto de `block()` que só existe nesse script, não
é prova, sozinha, de que aquele script rodou de verdade -- pode vir de
uma camada de segurança separada (o classificador do "Auto Mode") que
aparenta ler o conteúdo do script sem executá-lo. A forma de checar
com confiança: um marcador de gravação (log/arquivo de estado) que só
existe se o script realmente rodou até aquele ponto -- não a palavra
da mensagem em si.

*Em detalhe técnico:* achado ao investigar por que uma correção salva
em `pre_commit_hygiene.sh` não parecia valer, mesmo depois de
confirmada em disco -- ver
[analysis.md](<analysis.md#2026-08-28-falha-aberta-do-filtro-if-e-ganchos-que-nunca-parecem-rodar>).
Sem fonte oficial que confirme isso por escrito -- registrado só pela
observação direta, ao vivo, nesta sessão, com a incerteza sobre a
causa exata explícita na entrada de `analysis.md` correspondente.

### 2026-08-28-jq-devolve-linha-com-retorno-de-carro-neste-ambiente

*Em resumo:* `jq -r` (modo texto puro, sem aspas) devolve cada linha
terminada em `\r\n`, não só `\n`, neste ambiente (Windows/Git Bash) --
lida com `while IFS= read -r linha; do ...; done < <(jq ...)`, o `\r`
sobra no fim de `$linha`, comparação contra uma chave sem esse
caractere sempre falha (parecem iguais na tela, mas são strings
diferentes de verdade).

*Em detalhe técnico:* achado escrevendo `synthesis_any_fresh_with_prefix`
(`lib/common.sh`, decisions/0013) -- a chave lida dentro do laço nunca
batia contra `.fatos[$k]`, mesmo sendo visualmente idêntica à chave
gravada. `xxd` no valor confirmou o byte `0d` (`\r`) sobrando no fim.
`read -r` só corta o `\n` final, nunca um `\r` que sobrar antes dele.
Mitigação: cortar `\r` explicitamente depois do `read`
(`chave="${chave%$'\r'}"`) em qualquer laço que consome saída de `jq`
linha a linha neste projeto. Funções que só capturam um valor único
via `$(...)` (a maioria do resto de `lib/common.sh`) não são afetadas
-- o problema é específico de laço linha a linha sobre múltiplas
linhas de saída.

### 2026-08-28-grep-p-exige-locale-utf-8-neste-ambiente

*Em resumo:* `grep -P` (modo de expressão regular mais completo) falha
em silêncio -- ou com erro explícito de locale -- ao usar um caractere
fora do intervalo básico (ex.: `á`, `ó`) neste ambiente (Windows/Git
Bash), porque `-P` exige um ambiente de idioma (`locale`) UTF-8, que
não está configurado por padrão aqui. Também não é possível combinar
`-E` e `-P` na mesma chamada -- `grep` recusa com erro.

*Em detalhe técnico:* achado escrevendo a checagem de tom pessoal em
`pre_edit_safety.sh` (item 16) -- um padrão com `[aá]`/`[oó]` sob `-P`
devolvia "grep: -P supports only unibyte and UTF-8 locales" neste
ambiente. Mitigação: usar `-E` (expressão regular estendida, POSIX) em
vez de `-P` sempre que o padrão não precisar de nenhum recurso
exclusivo de `-P` (como os grupos de caractere acentuado usados aqui,
que `-E` já cobre sem problema) -- evita o problema de locale por
completo, em vez de forçar a variável de ambiente como já feito para
emoji (`LC_ALL=C.UTF-8`, ver `has_emoji` em `lib/common.sh`).

### 2026-08-29-nome-de-variavel-colide-com-variavel-especial-do-bash

*Em resumo:* uma variável chamada `BASH_COMMAND`, dentro de um script
de gancho, nunca guarda o valor atribuído a ela -- `BASH_COMMAND` é o
nome de uma variável especial do próprio Bash, atualizada sozinha, sem
aviso, a cada comando executado (existe pra uso em armadilhas de
depuração). Qualquer atribuição própria a esse nome é sobrescrita
assim que o próximo comando começa a rodar, inclusive o comando
seguinte que tentaria usar o valor atribuído.

*Em detalhe técnico:* achado escrevendo a isenção de leitura
obrigatória pra comandos `git`/`gh` em `pre_mandatory_reading_guard.sh`
-- `BASH_COMMAND=$(field '.tool_input.command')` seguido de
`echo "$BASH_COMMAND" | grep ...` nunca via o comando real; `bash -x`
confirmou que, no momento em que o `echo` roda, `$BASH_COMMAND` já
tinha sido reescrito pelo próprio Bash com o texto-fonte do comando
`echo` que estava prestes a rodar (efeito colateral autorreferente).
Mitigação: nunca nomear variável própria igual a uma variável especial
do Bash (`BASH_COMMAND`, `BASH_SUBSHELL`, `PIPESTATUS`, `RANDOM`, entre
outras) -- os demais ganchos de git deste módulo (`pre_git_rules.sh`,
`pre_commit_hygiene.sh`) já usavam o nome `COMMAND`, sem colisão;
mesmo nome adotado aqui.

### 2026-08-29-core-hookspath-aponta-pra-pasta-principal-nao-pra-worktree

*Em resumo:* este repositório configura `core.hooksPath` apontando
pra pasta principal (`scripts/hooks/` fora de qualquer worktree) --
editar um gancho nativo do git (`scripts/hooks/pre-commit`, por
exemplo) dentro de uma worktree de tarefa não muda o gancho que roda
de verdade ali. Um `git commit` real, na própria worktree, continua
usando a versão antiga, sem a correção, até a tarefa ser mesclada em
`develop` e a pasta principal atualizada.

*Em detalhe técnico:* confirmado com `git config --get core.hooksPath`
(devolveu o caminho absoluto da pasta principal) e
`git rev-parse --git-common-dir` (mesmo `.git` compartilhado entre
worktrees). Achado tentando confirmar ao vivo, com um `git commit` de
verdade, a correção de
[decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>)
-- o commit continuou bloqueado com a mensagem antiga, mesmo com a
correção já salva em disco na worktree, e com a mesma correção já
validada, momentos antes, num repositório de rascunho isolado.
Mitigação usada: `--no-verify` nesse commit específico, autorizado
explicitamente pelo usuário -- a validação de verdade, num repositório
de teste separado (fora da worktree e fora da pasta principal), é o
caminho que já funciona pra confirmar um gancho nativo de git antes de
ele estar disponível pra pasta principal de verdade.

### 2026-09-07-arquivos-do-modulo-somem-do-disco-junto-com-a-remocao-do-remoto

*Em resumo:* tirar este módulo do controle de versão remoto (commit
`3277638`, "Retira o modulo de conformidade e ferramentas internas do
repositorio remoto") não deixou os arquivos no disco, gitignorados --
apagou os 28 arquivos de verdade da árvore de trabalho, porque a
remoção foi feita como exclusão normal de arquivo rastreado (`git rm`
implícito num commit), não como "parar de rastrear, mantendo o
arquivo" (`git rm --cached`). Uma sessão que confia só no que existe
em disco, sem checar o histórico do git antes de concluir que um
arquivo "nunca existiu" ou "foi perdido de vez", recria do zero algo
que já existia por completo -- exatamente o que aconteceu com este
`tasks.md` (recriado na versão `0.1.0`, quando a versão real já estava
em `0.10.0`, com nove versões de pendências e resoluções perdidas até
a recuperação).

*Em detalhe técnico:* os 28 arquivos de `modulos/conformidade/` (sete
de `docs/`, vinte de `decisions/` mais o índice) confirmados ausentes
do disco por `Glob`/leitura direta, apesar de `HANDOFF.md` (raiz)
afirmar que esse material "segue existindo e funcionando só neste
computador". Recuperação: `git ls-tree -r --name-only
<commit-de-remocao>^ -- modulos/conformidade` pra listar o conteúdo
completo antes da remoção, seguido de `git show
<commit-de-remocao>^:<caminho> > <caminho>` por arquivo -- o blob
continua acessível no histórico do git independente de o arquivo ter
sido apagado do disco e adicionado ao `.gitignore` depois. Mitigação
geral: antes de recriar do zero qualquer arquivo deste módulo (ou de
qualquer material local-only citado como "existente" em documentação),
checar `git log --all -- <caminho>` primeiro -- reconstruir de memória
ou do zero descarta histórico real que ainda está recuperável.

### 2026-09-10-cwd-do-gancho-nao-acompanha-cd-dentro-do-proprio-comando

*Em resumo:* o campo "pasta atual" que o Claude Code entrega a um
gancho (`.cwd`) reflete a pasta real da sessão -- não muda por causa
de um `cd` escrito dentro do próprio comando de Bash (ex.: `cd
.claude/worktrees/tarefa && git commit ...`). Um gancho que decide algo
a partir desse campo (como `pre_git_rules.sh`, checando a branch ativa
antes de liberar um commit) avalia a pasta errada nesse caso -- vê a
pasta onde a sessão realmente está (ex.: a pasta principal, branch
`develop`), não o destino do `cd`. Único jeito confiável de trabalhar
"dentro" de uma worktree, pra esse campo bater com a realidade: usar a
ferramenta própria que move a sessão de verdade (`EnterWorktree`),
nunca `cd` só dentro de um comando.

*Em detalhe técnico:* `pre_git_rules.sh` bloqueia um commit legítimo,
destinado à branch de tarefa de uma worktree criada fora da ferramenta
`EnterWorktree`, quando o comando usa `cd <worktree> && git commit`
-- confirma um relato de outra sessão (ver
[analysis.md](<analysis.md#2026-08-29-relatorio-de-outra-sessao-e-reset-da-ficha-no-evento-resume>),
item 3). Não é defeito do gancho em si -- ele confia num dado que só
é preciso quando o fluxo correto (`EnterWorktree`) é seguido; o
problema é confiar em `.cwd` sem essa garantia.

### 2026-12-19-divisao-por-barra-em-bash-descarta-o-campo-vazio-antes-da-primeira-barra

*Em resumo:* dividir uma string por `/` num laço `for parte in $combinado`
(com `IFS='/'`), em bash, nunca produz um campo vazio pro trecho antes
da primeira barra -- um caminho absoluto estilo Unix (`/home/...`)
perde a barra inicial depois de reconstruído campo a campo, porque o
campo vazio que a própria divisão produziria ali é descartado pelo
mesmo filtro que já ignora `.`/string vazia (necessário pra não
acumular campo vazio no meio do caminho, por ex. duas barras seguidas).

*Em detalhe técnico:* achado isolando `resolve_path_string`
(`lib/common.sh`) antes de editar qualquer coisa nesta rodada --
`resolve_path_string "/tmp/x" "a.md"` devolvia `"tmp/x/a.md"`, sem a
barra inicial, fazendo qualquer checagem `-f`/`-d` contra o resultado
nunca achar o arquivo de verdade num caminho absoluto de ambiente
Unix/Linux (caminho estilo Windows, `H:/...`, não sofre disso -- a
letra de unidade já é um campo não vazio por si só, então o bug nunca
apareceu nos testes anteriores deste módulo, feitos nesse outro
ambiente). Mitigação: guardar, antes do laço de divisão, se a string
de entrada começava com `/` (`[[ "$base" == /* ]] && prefixo="/"`) e
reaplicar esse prefixo no resultado final, depois de reconstruído
campo a campo -- não dá pra simplesmente parar de descartar o campo
vazio (quebraria a prevenção de barra dupla no meio do caminho, já
necessária antes desta correção). Testado isoladamente, antes e depois
da correção, com caminho absoluto Unix e caminho estilo Windows --
instructions_file_path (peça 1, `lib/convencao.sh`), que depende desta
função pra resolver `.claude/instrucoes-caminho` contra
`CLAUDE_PROJECT_DIR`, nunca encontrava o arquivo de instruções em
ambiente Linux antes desta correção.

### 2026-12-19-gancho-agent-trava-sozinho-quando-transcript-fica-grande-demais

Gancho nativo `"type": "agent"` que precisa ler o transcript inteiro
da sessão (pra confirmar instrução cumprida, ou pra auditar tudo do
zero) trava sozinho, sem rota de saída, quando esse arquivo já cresceu
além do limite de uma chamada só da ferramenta Read -- confirmado ao
vivo, erro colado numa conversa real: "Transcript file (2.5MB) exceeds
Read tool[...] limit", repetido, reformulado, a cada tentativa de
terminar a resposta, nunca avançando. Some-se a isso, na mesma
sessão, o limite já conhecido de acesso a ferramenta sob modo
automático (ver decisions/0014) -- as duas causas juntas criam um
bloqueio sem saída prática além de `AUTORIZO-TRAVA`. Resolvido
removendo o gancho nativo `agent` por completo pros dois papéis
afetados, trocando por subagente real (ferramenta Agent comum, nunca
sub-sessão de gancho nativo), que lê o transcript em pedaços
(offset/limit) quando for grande -- ver
[decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>).

### 2026-12-28-core-commentchar-auto-so-e-decidido-dentro-do-commit

*Em resumo:* com `core.commentChar=auto`, o git escolhe o caractere de
comentário na hora do commit; um vigia, que é outro processo, só enxerga
`#` -- não acha a linha de tesoura do `git commit -v` nem tira o modelo
comentado, e pode barrar por engano.

*Em detalhe técnico:* conferido no git 2.47.3. `git stripspace
--comment-lines` e `--strip-comments` seguem `core.commentChar` (inclusive
de vários caracteres), mas `auto` só é resolvido pelo próprio commit. Ver
[decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

### 2026-12-28-git-grava-linha-de-comentario-em-commit-sem-editor

*Em resumo:* num commit sem editor (`-m`, `-F`), o git grava as linhas
que começam com o caractere de comentário; com editor, tira. O vigia
`commit-msg` não tem como saber se houve editor.

*Em detalhe técnico:* `GIT_EDITOR=:` chega também quando o editor do
ambiente é `:` e o git montou o modelo com comentários. Por isso a
mensagem inteira é conferida com as linhas de comentário, e título e
corpo sem elas ([decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>)).

### 2026-12-28-operacoes-do-git-que-gravam-commit-sem-pre-commit

*Em resumo:* nem todo commit novo passa pelos vigias `pre-commit` e
`commit-msg`: cherry-pick e revert sem conflito, `am`, `merge --ff-only`
e `pull --ff-only` gravam commit na branch atual sem chamá-los.

*Em detalhe técnico:* conferido no git 2.47.3, com os vigias embrulhados
num repositório de teste. Passam por `pre-commit`: `commit`, `commit
--amend`, `merge --squash` seguido de `commit`, cherry-pick com conflito
terminado por `commit`, e o commit que termina uma mesclagem com conflito.
`merge --no-ff` sem conflito passa por `pre-merge-commit` e `commit-msg`.
Ver [decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>) e [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).

### 2026-12-28-merge-head-marca-toda-mesclagem-que-cria-commit

*Em resumo:* o sinal do git de que o commit em curso termina uma
mesclagem é `MERGE_HEAD`, presente nos vigias de toda mesclagem que cria
commit; o título da mensagem não serve.

*Em detalhe técnico:* conferido no git 2.47.3: existe em `merge --no-ff`
sem conflito (inclusive com `-m`), em `merge --no-commit` seguido de
`commit`, em mesclagem com conflito terminada por `commit` ou `merge
--continue` e em `pull` que mescla; nunca em `merge --squash`,
cherry-pick ou revert. Usado por `mesclagem_em_andamento` ([decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>),
[decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>)).

### 2026-12-28-ls-remote-exit-code-2-quer-dizer-branch-inexistente

*Em resumo:* `git ls-remote --exit-code --heads <remoto>
refs/heads/<nome>` sai com código 2 quando a branch não existe no remoto,
e com outro código diferente de zero quando o remoto não responde -- dá
pra separar "não existe" de "não deu pra saber".

*Em detalhe técnico:* `--heads` segue aceito no git 2.47.3; a forma nova
`--branches` não existe antes do git 2.46. Usado por `ponta_da_branch`
([decisions/0078](<../decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>)).

### 2026-12-28-vigias-recebem-o-indice-do-commit-em-git-index-file

*Em resumo:* em `git commit -a` e `git commit <caminho>`, o git monta um
índice temporário e o passa aos vigias em `GIT_INDEX_FILE`; `git diff
--cached` rodado nesse ambiente mostra o que vai mesmo pro commit.

*Em detalhe técnico:* conferido no git 2.47.3. Por isso o juiz chamado
pelo vigia recebe o ambiente que o git deu ao vigia ([decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>)).

### 2026-12-28-git-rele-a-mensagem-e-o-indice-depois-do-commit-msg

*Em resumo:* o git relê o arquivo da mensagem depois do vigia
`commit-msg` e grava o índice que estiver lá, e aceita outro commit
rodado de dentro desse vigia -- um comando chamado pelo vigia que mexa na
mensagem ou no índice muda o commit sem ninguém ver.

*Em detalhe técnico:* por isso o vigia compara a mensagem e o índice
antes e depois do juiz e barra se mudou, e barra commit feito de dentro
de um assistente do módulo ([decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>)).

### 2026-12-28-git-status-regrava-o-indice-de-outra-pasta

*Em resumo:* `git status` regrava o índice da pasta quando consegue a
trava dele; quem só quer olhar outra pasta de trabalho precisa de
`git --no-optional-locks status`. E `git hash-object --stdin-paths` para
no primeiro caminho que não abre e, sem `--no-filters`, aplica os filtros
do repositório, que podem rodar programa.

*Em detalhe técnico:* o retrato das outras pastas de trabalho usa
`--no-optional-locks`, `--no-filters` e nenhum `-w`, e tira as somas uma
por uma se faltar alguma ([decisions/0079](<../decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>)).

### 2026-12-31-momento-mensagem-da-pessoa-dispara-sem-a-pessoa

*Em resumo:* na ferramenta de IA usada no projeto de origem, o momento "a pessoa
mandou uma mensagem" dispara também quando quem manda não é a pessoa,
e a entrada não diz de onde a mensagem veio.

*Em detalhe técnico:* pela documentação oficial da ferramenta (seção do momento de mensagem
enviada), ele dispara também numa tarefa agendada da sessão, num
assistente em segundo plano avisando que terminou e numa mensagem que
outra sessão manda; a entrada traz só o texto e os dados comuns. O
registro local da conversa marca a origem de cada mensagem, num formato
interno, sem documentação. Ver
[findings.md](<findings.md#2026-12-31-mensagem-que-nao-e-da-pessoa-contava-como-da-pessoa>).

### 2026-12-31-git-aceita-opcao-abreviada-e-apelido

*Em resumo:* o git aceita qualquer começo de uma opção longa que só ela tenha
(`--no-verif` é `--no-verify`), e troca um apelido pelo comando que ele
define -- conferir o comando pelo texto exato deixa passar os dois.

*Em detalhe técnico:* conferido no git 2.47.3: `git commit --no-verif` pula o `pre-commit`;
`--no-ver` o git recusa (também é começo de `--no-verbose`);
`--config-env` aceita o valor junto (`=`) ou na palavra seguinte;
`-c alias.<nome>=<valor>` vale só naquele comando; apelido com nome de
comando do próprio git nunca é usado; `--exec-path` sozinho mostra a
pasta e para. Ver
[decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>).

### 2026-12-31-gh-pr-new-e-sinonimo-de-gh-pr-create

*Em resumo:* `gh pr new` abre PR, igual a `gh pr create`.

*Em detalhe técnico:* `gh pr create --help` (gh 2.107.0) lista `gh pr new` em ALIASES. Ver
[decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>).

### 2026-12-31-gh-api-f-manda-sempre-texto

*Em resumo:* no `gh api`, `-f` manda o valor sempre como texto; `-F` converte `null`,
`true`, `false` e número no tipo de JSON certo.

*Em detalhe técnico:* conferido com o gh 2.107.0 montando o pedido contra uma porta local
fechada (`GH_DEBUG=api`, `GH_HOST=127.0.0.1:9`): `-f
required_status_checks=null` sai como `"null"` e `-f ...=0` como `"0"`.
Ver [findings.md](<findings.md#2026-12-31-protecao-de-branch-no-github-com-nomes-fixos-e-valores-como-texto>).

### 2026-12-31-remocao-de-pasta-de-tarefa-por-gancho-fica-com-o-gancho

*Em resumo:* na ferramenta de IA usada no projeto de origem, com o gancho de remover
pasta de tarefa ligado, a ferramenta não remove a pasta: o gancho é que
remove.

*Em detalhe técnico:* pela documentação oficial da ferramenta: o momento de remover só
dispara pra pasta criada pelo gancho de criar; com o gancho terminando
com sucesso e a pasta ainda lá, a ferramenta não recorre ao git; com
código de erro e a pasta ainda lá, a remoção falha e a pasta fica; a
branch nunca é apagada pela ferramenta. Ver
[decisions/0085](<../decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md>).

### 2026-12-31-ferramenta-sem-acao-propria-de-listar-arquivos

*Em resumo:* a ferramenta de IA usada no projeto de origem, em alguns sistemas, não
tem a ação própria de listar arquivos por nome: lista pelo terminal.

*Em detalhe técnico:* pela documentação oficial da ferramenta: em macOS, Linux e WSL, as
ações de listar arquivos e de buscar texto ficam fora do conjunto
padrão, e a busca roda como comando de terminal; um assistente só as
recebe de volta listando-as e deixando o terminal de fora. Ver
[decisions/0088](<../decisions/0088-assistentes-listam-arquivos-pelo-git.md>).

### 2026-12-31-git-poe-aspas-em-nome-com-acento

*Em resumo:* `git diff --name-only` (e parecidos) devolve o nome com acento entre
aspas e com o acento em código; com `-z`, cada nome sai como é,
separado por NUL.

*Em detalhe técnico:* é a configuração `core.quotePath`, ligada por padrão: `decisões.txt`
sai `"decis\303\265es.txt"`. Partir a lista em espaços quebra também o
nome com espaço. Ver
[decisions/0082](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>).

### 2026-12-31-jq-devolve-o-que-leu-antes-do-erro

*Em resumo:* o `jq` devolve os valores que conseguiu ler antes de um erro de leitura,
mesmo terminando com erro.

*Em detalhe técnico:* conferido no jq 1.7: `printf '"a": 1' | jq .` devolve `"a"` e só depois
falha. Pra saber se um texto inteiro é um JSON só, lê-se com `-s` e
confere-se que veio um valor. Ver
[decisions/0084](<../decisions/0084-resposta-do-juiz-lida-no-fim-sem-cerca.md>).

### 2026-12-31-registro-de-referencias-diz-se-a-copia-do-remoto-veio-de-envio

*Em resumo:* o git anota, a cada mudança de uma cópia de remoto
(`refs/remotes/...`), se ela veio de um envio ou de uma busca; e o mesmo
commit reaplicado por rebase ou cherry-pick sem conflito tem o mesmo
`git patch-id`.

*Em detalhe técnico:* conferido no git 2.47.3: com o registro de
referências ligado (o padrão numa pasta de trabalho), a última entrada de
`git reflog show <cópia do remoto>` começa com `update by push` depois de
um envio, e com o comando da busca (`fetch ...`, `pull ...`) depois de uma
busca.
`git patch-id --stable` da mudança contra o primeiro pai não muda quando a
mesma mudança é reaplicada em outra base sem conflito. Ver
[decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 27-08-2026 | Criação inicial -- uma armadilha registrada. | Criação inicial do módulo |
| 0.2.0 | 28-08-2026 | Duas armadilhas novas registradas (falha aberta do filtro `if`; mensagem de bloqueio ao vivo não prova execução real do gancho). | Investigação da checagem de emoji disparando fora de contexto |
| 0.3.0 | 28-08-2026 | Armadilha nova registrada (`jq` devolve `\r\n` neste ambiente, quebrando comparação de chave em laço linha a linha). | Correção do bloqueio real dos ganchos de conformidade |
| 0.4.0 | 28-08-2026 | Armadilha nova registrada (`grep -P` exige locale UTF-8 neste ambiente, e não pode ser combinado com `-E`). | Resolução de [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>) |
| 0.5.0 | 29-08-2026 | Armadilha nova registrada (nome de variável própria colidindo com variável especial do Bash, `BASH_COMMAND`). | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.6.0 | 29-08-2026 | Armadilha nova registrada (`core.hooksPath` aponta pra pasta principal, não pra worktree -- gancho nativo do git editado numa worktree só é validado ao vivo depois do merge). | Resolução de [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) |
| 0.7.0 | 10-09-2026 | Armadilha nova registrada (`.cwd` do gancho não acompanha `cd` escrito dentro do próprio comando -- só `EnterWorktree` move a sessão de verdade). | Reprodução ao vivo do relato de `pre_git_rules.sh` bloqueando commit legítimo numa worktree |
| 0.7.0 | 07-09-2026 | Armadilha nova registrada (remoção do módulo do remoto apagou os arquivos de verdade da árvore de trabalho, não só do controle de versão -- recuperados do histórico do git). | Recuperação do módulo, ausente do disco desde a remoção em `3277638` |
| 0.8.0 | 19-12-2026 | Armadilha nova registrada (divisão por `/` em bash descarta o campo vazio antes da primeira barra, quebrando `resolve_path_string` em caminho absoluto estilo Unix). | Implementação das sete peças genéricas de convenção de projeto |
| 0.9.0 | 19-12-2026 | Armadilha nova registrada (gancho `agent` trava sozinho quando o transcript fica maior que o limite de uma chamada de Read, somado ao limite já conhecido de acesso a ferramenta no modo automático). | Resolução de [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) |
| 0.10.0 | 28-12-2026 | Oito armadilhas novas do git: caractere de comentário automático só decidido dentro do commit; linha de comentário gravada em commit sem editor; operações que gravam commit sem `pre-commit`; `MERGE_HEAD` em toda mesclagem que cria commit; código 2 do `ls-remote`; índice do commit em `GIT_INDEX_FILE`; mensagem e índice relidos depois do `commit-msg`; `git status` regravando o índice de outra pasta. | Resolução de [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>) a [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.11.0 | 31-12-2026 | Nove armadilhas novas: momento de mensagem da pessoa disparando sem a pessoa; opção abreviada e apelido do git; `gh pr new`; `gh api -f` mandando texto; remoção de pasta de tarefa por gancho ficando com o gancho; ferramenta sem ação própria de listar arquivos; aspas do git em nome com acento; `jq` devolvendo o que leu antes do erro; registro de referências dizendo se a cópia do remoto veio de envio, e o mesmo `patch-id` pro commit reaplicado. | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
