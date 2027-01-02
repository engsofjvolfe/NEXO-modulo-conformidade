# Findings — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Findings |
| Versão | 0.30.0 |
| Data | 01-01-2027 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Achados confirmados (por leitura de código, teste ao vivo, ou os dois)
> sobre este módulo — cada entrada datada.
>
> Checa se o código já existente bate com o requisito que `concept.md`
> já descreve -- nunca o contrário: um achado aqui não muda o que
> `concept.md` diz que deveria existir, só revela onde o código diverge
> disso (a divergência vira pendência em `tasks.md`). Pode acontecer a
> qualquer momento: antes de `architecture.md` existir, ou depois,
> quando a implementação revela algo não previsto no desenho.
>
> Um achado, uma vez escrito, não é apagado nem reescrito se deixar de
> valer depois (mudança real de código, por exemplo) — ganha uma entrada
> nova, datada, dizendo o que mudou. Igual ADR: acrescenta, não
> reescreve por cima.
>
> Cada entrada segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> âncora explícita, campo `Confirmado por` com valor fixo, resumo
> simples, depois detalhe técnico.

## Índice
- [Achados](#achados)
- [Controle de versão](#controle-de-versão)

## Achados

### 2026-09-04-worktree-nova-nunca-via-agentes-hooks-nem-modulo-conformidade

**Confirmado por:** teste ao vivo.

*Em resumo:* uma worktree nova, criada do jeito que todo o resto do
projeto exige (`EnterWorktree`), nunca enxergava `.claude/agents`,
`.claude/hooks` nem `modulos/conformidade` -- as três pastas ficam de
propósito fora do controle de versão, e `git worktree add` só traz
conteúdo já versionado. Corrigido -- ver
[decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>).

*Em detalhe técnico:*
- Achado dentro de uma tarefa do módulo `motor`, sessão nova, worktree
  nova: os quatro agentes de revisão de PR não apareciam na lista de
  agentes disponíveis da sessão; `.claude/agents`, `.claude/hooks` e
  `modulos/conformidade` não existiam no disco daquela worktree.
- Ao mesmo tempo, confirmado que os ganchos do evento `Stop`
  (`.claude/settings.json`, só existe na pasta principal) disparavam
  normalmente de dentro dessa mesma worktree -- um deles citou o
  horário exato do último commit, conferido contra `git log` real e
  batendo com exatidão. Ou seja, `${CLAUDE_PROJECT_DIR}` já resolvia
  certo; o problema era mais estreito (caminho relativo sem esse
  prefixo dentro de texto de gancho, e a lista de agentes nomeados,
  que parece carregar da pasta atual da sessão, não de
  `${CLAUDE_PROJECT_DIR}`).
- Raciocínio completo, alternativas descartadas e teste da correção em
  si: [decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>).

### 2026-08-27-funcoes-novas-testadas-isoladamente

**Confirmado por:** teste ao vivo.

*Em resumo:* as três funções/lógicas novas escritas para as ADRs 0001,
0002 e 0003 funcionam como desenhado, testadas fora do fluxo real de
um gancho (sem simular uma chamada de ferramenta), rodando o código
direto contra casos concretos.

*Em detalhe técnico:*
- `first_unread_mandatory_doc` (já existente, reaproveitada pela ADR
  0001): registro vazio devolve o primeiro documento da lista;
  registro com os seis documentos devolve vazio. Testado numa pasta de
  rascunho isolada, com `CLAUDE_PROJECT_DIR` apontando pra lá, sem
  tocar no estado real da sessão.
- `paths_equal` (ADR 0002): três casos -- mesma pasta com letra de
  unidade em caixa diferente (`H:/...` vs `h:/...`, considerados
  iguais); pastas realmente diferentes (consideradas diferentes);
  barra invertida do Windows de um lado só (considerado igual ao
  caminho com barra normal). Os três bateram o esperado.
- Heurística de esquema embutido (ADR 0003, bloco `awk` dentro de
  `pre_commit_hygiene.sh`): bloco com `description` dentro de um
  esquema válido (`type`+`required`+`properties`) detectado; o mesmo
  bloco sem `description` não gerou alarme falso.

### 2026-08-27-sintaxe-e-json-validos

**Confirmado por:** teste ao vivo.

*Em resumo:* os quatro scripts alterados/criados hoje (`lib/common.sh`,
`pre_mandatory_reading_guard.sh`, `pre_commit_hygiene.sh`,
`stop_fact_check.sh`) têm sintaxe de shell válida, e `settings.json`
continua um JSON válido depois da edição.

*Em detalhe técnico:* `bash -n <arquivo>` (checagem de sintaxe sem
executar) rodado nos quatro, um de cada vez -- os quatro devolveram
código de saída 0. `jq empty settings.json` confirmou JSON bem
formado.

### 2026-08-27-restricao-de-read-testada-isoladamente

**Confirmado por:** teste ao vivo.

*Em resumo:* a correção do loophole de `Read` em
`pre_mandatory_reading_guard.sh` ([decisions/0006](<../decisions/0006-read-so-libera-os-seis-documentos-obrigatorios-enquanto-faltar-algum.md>))
funciona como desenhado, testada fora do fluxo real de um gancho (JSON
de entrada fabricado, via stdin, contra uma cópia isolada dos
scripts).

*Em detalhe técnico:* três casos, numa pasta de rascunho isolada, com
`CLAUDE_PROJECT_DIR` apontando pra lá (sem nenhum dos seis documentos
obrigatórios "lidos" ainda, `read-log.txt` vazio): `Read` de um arquivo
fora da lista de seis bloqueou (código de saída 2, mensagem nomeando o
documento faltante); `Read` de um dos seis (comparado pelo nome do
arquivo) passou (código de saída 0); `Bash` continuou bloqueado, igual
ao comportamento já existente antes desta correção -- sem regressão.
Sintaxe de todos os scripts alterados (`pre_mandatory_reading_guard.sh`,
`pre_bash_search_guard.sh`, `stop_fact_check.sh`) conferida com
`bash -n`; `.claude/settings.json` conferido com `jq empty` -- os
quatro sem erro.

### 2026-08-28-padrao-de-emoji-incluia-bloco-de-setas-tipograficas

**Confirmado por:** teste ao vivo.

*Em resumo:* o padrão de detecção de emoji continha o bloco Unicode
"Arrows" (`\x{2190}-\x{21FF}`), usado por caracteres tipográficos
comuns como "→" e "↔" -- não emoji. Esse bloco bloqueava, por engano,
qualquer commit tocando texto com essas setas, presentes o tempo todo
na prosa deste projeto (`MANUAL.md`, vários `docs/` de módulo).

*Em detalhe técnico:* achado tentando commitar o trabalho desta
sessão -- confirmado comparando o intervalo contra `emoji-data.txt` do
Unicode Consortium: `\x{2190}-\x{21FF}` é o bloco base "Arrows",
diferente de `\x{2B00}-\x{2BFF}` ("Miscellaneous Symbols and Arrows",
que inclui setas com apresentação de emoji por padrão). Padrão
corrigido em `lib/common.sh` (`EMOJI_PATTERN`): bloco de setas simples
removido, blocos de bandeira (`\x{1F1E6}-\x{1F1FF}`) e técnico diverso
(`\x{2300}-\x{23FF}`, relógio/ampulheta) acrescentados -- cobertura
mais completa, sem incluir blocos que também são pontuação comum
("Geometric Shapes", `©`/`®`/`™`). Testado isoladamente: seta simples
não aciona mais o bloqueio; emoji real, bandeira de país e símbolo de
relógio continuam acionando.

### 2026-08-28-checagens-de-emoji-esquema-licenca-e-antes-depois-no-momento-da-edicao

**Confirmado por:** teste ao vivo.

*Em resumo:* as regras "nunca usar emoji", "esquema de dado é dado
puro", "tabela de cabeçalho carrega linha de Licença" e "documento
nunca versionado não usa linguagem de antes-e-depois" (CLAUDE.md,
Regras gerais) só tinham checagem mecânica no momento do commit
(`pre_commit_hygiene.sh`) -- movidas agora pro momento da própria
edição (`pre_edit_safety.sh`, itens 9 a 12), mesmo padrão já aplicado
antes a outras seis regras nesta sessão.

*Em detalhe técnico:* quatro casos positivos (deve bloquear) e três
casos negativos (não deve bloquear), todos com JSON de entrada
fabricado via stdin, fora do fluxo real de um gancho, numa pasta de
rascunho isolada (`CLAUDE_PROJECT_DIR` apontando pra lá, síntese
pré-populada com os seis documentos obrigatórios "lidos"):
- Emoji num texto novo: bloqueou (código de saída 2). Texto sem emoji:
  passou (código de saída 0).
- Bloco `\`\`\`yaml` embutido com `required`+`type`+`description`:
  bloqueou. Esquema puro (`schemas/*.json` sem `description`/
  `example`): passou.
- Tabela `Campo | Valor` sem linha de Licença: bloqueou. A mesma
  tabela com linha de Licença: passou.
- Texto com "era assim, ficou assim" num arquivo `.md` sem nenhum
  commit no histórico (`git log` vazio pro caminho): bloqueou, citando
  o caminho do arquivo e a regra do CLAUDE.md.

### 2026-08-28-autoportao-de-pre-commit-hygiene-testado-isoladamente

**Confirmado por:** teste ao vivo.

*Em resumo:* o auto-portão acrescentado em `pre_commit_hygiene.sh`
([decisions/0011](<../decisions/0011-auto-portao-contra-falha-aberta-do-filtro-if.md>))
sai (`exit 0`) de verdade quando o comando não contém `git commit`,
testado isoladamente (chamada direta do script via stdin, fora do
fluxo real de um gancho e fora de qualquer camada de segurança da
sessão).

*Em detalhe técnico:* comando fabricado sem `git commit` mas com um
emoji embutido (caso que, antes da correção, teria disparado a
checagem de emoji da mensagem de commit) -- devolveu código de saída 0
sem nenhuma mensagem, confirmando que o auto-portão intercepta antes
de qualquer checagem interna rodar. A instrução equivalente nos dois
ganchos `agent` (revisão de commit, revisão de preview) não pôde ser
testada da mesma forma -- ver
[pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)
e a pendência em [tasks.md](tasks.md).

### 2026-08-28-sessionstart-sem-matcher-reseta-a-ficha-na-compactacao

**Confirmado por:** teste ao vivo.

*Em resumo:* o bloco de `SessionStart` que roda `session_start_reset.sh`
não tinha `matcher`, então disparava em todo sub-evento -- inclusive
`compact` (resumo automático do histórico numa conversa longa), não só
no início/retomada/limpeza de verdade da sessão. Como
`session_start_reset.sh` apaga o registro inteiro de leitura/edição da
sessão (a ficha, `synthesis.json`), isso apagava o progresso no meio
da conversa.

*Em detalhe técnico:* reproduzido ao vivo, na mesma sessão que
descobriu o defeito: a leitura manual obrigatória (os seis documentos
da cascata V-Model) reapareceu como bloqueio, repetidas vezes, depois
de já ter sido satisfeita e confirmada mais cedo na mesma conversa --
sem nenhuma ação do lado de quem estava conduzindo a sessão que
justificasse isso. Corrigido acrescentando `"matcher":
"startup|resume|clear"` ao bloco em `.claude/settings.json` -- o
segundo bloco do array `SessionStart`, que roda `session_start_reset.sh`
e `session_start_import_check.sh`. `jq empty .claude/settings.json`
confirmou JSON bem formado depois da mudança.

### 2026-08-28-corrupcao-e-perda-de-fato-na-ficha-por-escrita-concorrente

**Confirmado por:** teste ao vivo.

*Em resumo:* independente do achado acima, um lote de leituras em
paralelo (vários `Read` na mesma resposta) truncou a ficha
(`synthesis.json`) pra 0 bytes -- e, uma vez vazia, ela nunca se
recuperava sozinha, travando a leitura manual obrigatória de forma
permanente, mesmo depois de reler os seis documentos várias vezes.

*Em detalhe técnico:* `synthesis_bump`/`synthesis_set`
(`lib/common.sh`) escreviam sempre no mesmo nome de arquivo
intermediário fixo (`"${SYNTHESIS_FILE}.tmp"`) antes de mover por cima
do arquivo real -- duas chamadas concorrentes (cada `Read` em paralelo
dispara seu próprio `post_read_track.sh`) competem pelo mesmo arquivo
intermediário, podendo truncá-lo. Uma vez truncado, `synthesis_init`
(`[[ -f "$SYNTHESIS_FILE" ]]`) só checava existência, não conteúdo --
um arquivo vazio "existe", então nunca era reconstruído. E `jq`, por
padrão, trata entrada vazia como sucesso silencioso (zero valores de
saída, sem erro nenhum) -- toda leitura seguinte lia o vazio, escrevia
o vazio de novo, num ciclo que nunca se corrigia sozinho. Confirmado
ao vivo: `.claude/hooks/state/synthesis.json` com 0 bytes, enquanto o
diário bruto (`read-log.txt`) mostrava as leituras acontecendo
normalmente -- prova de que o defeito era na ficha, não na leitura em
si.

Correção completa, com duas partes: `synthesis_init` passa a validar
conteúdo (`jq empty`), não só existência, reconstruindo do zero se o
arquivo estiver vazio ou inválido; e cada leitura+escrita da ficha
(`synthesis_bump`, `synthesis_set`) passa a rodar dentro de uma trava
baseada em `mkdir` (criar uma pasta é atômico entre processos,
inclusive no Windows), com quebra automática depois de ~5 segundos se
a trava ficar presa. A trava é necessária porque nome de arquivo
temporário único, sozinho, evita a corrupção mas não evita perda de
fato: cada processo concorrente lê o estado atual antes de escrever, e
quem termina por último apaga o que os outros escreveram nesse
meio-tempo. Teste isolado (dez chamadas concorrentes de verdade,
`&`/`wait`, numa pasta de rascunho): antes da trava, só quatro dos dez
fatos sobreviviam, mesmo sem corrupção; com a trava, os dez
sobreviveram, JSON continuou válido. `bash -n lib/common.sh` sem erro.

### 2026-08-28-autorizo-trava-disparado-por-texto-de-exemplo-citado

**Confirmado por:** teste ao vivo.

*Em resumo:* colar, na conversa, o conteúdo de um arquivo deste
projeto que continha o texto de exemplo "AUTORIZO-TRAVA: <motivo>."
(mostrando como a autorização deveria ser usada) foi suficiente pra
`user_prompt_submit.sh` registrar uma autorização de verdade -- sem
nenhuma decisão real de quem estava conduzindo a sessão.

*Em detalhe técnico:* o gancho comparava só se a mensagem continha a
palavra "AUTORIZO-TRAVA:", sem checar se havia um motivo de fato
escrito depois dela. Corrigido: o texto imediatamente depois de
"AUTORIZO-TRAVA:" é comparado contra o início do padrão do placeholder
literal ("<motivo>") -- se o texto começar assim, a autorização não é
registrada, mesmo havendo mais alguma coisa escrita depois (o restante
da frase onde o exemplo apareceu citado). Checar só o início, não o
texto inteiro, importa aqui: o texto capturado depois de
"AUTORIZO-TRAVA:" quase sempre tem algo mais depois do placeholder (o
resto da frase citada) -- exigir que o texto inteiro fosse exatamente
"<motivo>" não bloqueava esse caso real. Testado isoladamente: mensagem
citando "AUTORIZO-TRAVA: <motivo>. valeu" não autoriza; mensagem com
motivo de fato escrito autoriza normalmente. `bash -n
user_prompt_submit.sh` sem erro.

### 2026-08-28-lacuna-de-trava-mecanica-em-pitfalls-findings-decisions

**Confirmado por:** teste ao vivo.

*Em resumo:* `pitfalls.md`, `findings.md` (este arquivo) e
`decisions/` só eram checados por julgamento de IA no momento do
commit (`pre_commit_hygiene.sh`), sem nenhuma trava mecânica no
momento da própria edição -- diferente do resto do fluxo de escrita
de documentação, já movido pra esse momento em rodadas anteriores
deste módulo.

*Em detalhe técnico:* `pre_edit_safety.sh` ganha os itens 13 (achado
sem registro) e 14/15 (escolha sem ADR), que sinalizam -- nunca
travam sozinhos, porque decidir se algo revelou um achado ou envolveu
escolha real entre alternativas é julgamento de quem desenvolve, não
fato mecânico -- e destravam por uma frase de confirmação específica
(`"nada a registrar, confirmado"` ou `"sem alternativas reais,
confirmado"`, mais estreitas que `AUTORIZO-TRAVA`, resolvem só aquele
item) ou por `AUTORIZO-TRAVA`. `post_edit_track.sh` passa a registrar
na ficha quando `findings.md`, `pitfalls.md` e `decisions/*` são
tocados, pros dois itens novos consultarem.

Testado isoladamente, JSON de entrada fabricado via stdin, fora do
fluxo real de um gancho: escrever código num módulo sem `pitfalls.md`
nem `findings.md` tocados bloqueou (item 13); com a frase "nada a
registrar, confirmado" registrada, a mesma edição passou. Escrever em
`schemas/` sem nenhuma ADR nova em `decisions/` bloqueou (item 14/15);
com a frase "sem alternativas reais, confirmado" registrada, a mesma
edição passou. `bash -n pre_edit_safety.sh` e `bash -n
post_edit_track.sh` sem erro. Ver
[decisions/0013](<../decisions/0013-frescor-uniforme-de-leitura-substitui-permanencia.md>)
pra decisão de desenho relacionada (frescor uniforme de leitura).

### 2026-08-28-cascata-do-item-5-perdia-alternativa-de-schemas

**Confirmado por:** teste ao vivo.

*Em resumo:* a checagem de código do item 5 (última etapa da cascata
`concept.md` → `architecture.md` → `schemas/` → implementação) só
aceitava `architecture.md` como leitura fresca válida -- perdendo a
alternativa de `schemas/` que a checagem antiga (por edição) já tinha.
Um módulo sem pasta `schemas/` (ex.: este módulo, `conformidade`)
ficaria bloqueado sem necessidade real.

*Em detalhe técnico:* corrigido com `synthesis_any_fresh_with_prefix`
(`lib/common.sh`) -- aceita qualquer fato de leitura cuja chave comece
com o caminho da pasta `schemas/` do módulo, já que arquivo de esquema
não tem nome fixo (`synthesis_fresh` sozinha só cobre chave exata).
Escrevendo o teste isolado dessa função, uma segunda causa apareceu:
`jq` neste ambiente devolve cada linha terminada em `\r\n`, e o `\r`
sobrava no fim da chave lida num laço `while read`, fazendo a
comparação falhar sempre -- ver
[pitfalls.md](<pitfalls.md#2026-08-28-jq-devolve-linha-com-retorno-de-carro-neste-ambiente>).

Bateria de teste isolado, casos positivo e negativo pra cada ponto,
fora do fluxo real de um gancho: limite exato da janela de frescor
(idade 20 conta como fresco, idade 21 não); implementação liberada com
`architecture.md` não fresco mas um arquivo de `schemas/` fresco;
implementação bloqueada com nem um nem outro fresco; fato de
`schemas/` de um módulo (`testmod20`) não satisfaz a checagem de outro
módulo com nome parecido (`testmod2`); item 6 -- `Write` sobrescrevendo
`handoff.md` já existente sem leitura fresca bloqueou, mesmo sem
passar pelo item 1 (que só cobre `Edit`); item 7 -- mesmo teste pra
`modulos/README.md`; item 8 -- mesmo teste pra `TASKS.md` (raiz); e um
caso de falso positivo da correção do placeholder de `AUTORIZO-TRAVA`
(mensagem "AUTORIZO-TRAVA: <verificação manual: já testei isso a
mão>" -- começa com `<` mas não é o texto de exemplo -- autorizou
normalmente, sem bloquear por engano). `bash -n lib/common.sh` e
`bash -n pre_edit_safety.sh` sem erro depois da correção.

### 2026-08-28-formato-de-resposta-errado-em-todo-gancho-agent-e-prompt

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* os sete pontos do sistema que usavam uma segunda
inteligência artificial (seis do tipo "agent", um do tipo "prompt",
mais simples) pediam a ela uma resposta no formato de um gancho comum
(`hookSpecificOutput.permissionDecision`/`decision`) -- formato que o
Claude Code não reconhece pra esse tipo de gancho, que só entende
`{"ok": true}` ou `{"ok": false, "reason": "..."}`. Na prática, nenhum
dos sete bloqueava de verdade, mesmo quando a segunda inteligência
artificial raciocinava certo.

*Em detalhe técnico:* confirmado lendo a documentação oficial do
Claude Code direto (Hooks reference, seções "Prompt-based hooks" e
"Agent-based hooks"), não resumida por outra fonte. Corrigido nos sete
pontos -- ver
[decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>).

### 2026-08-28-modo-automatico-da-sessao-nega-ferramenta-a-gancho-agent

**Confirmado por:** teste ao vivo.

*Em resumo:* mesmo depois de corrigido o formato de resposta acima,
um gancho do tipo "agent" continuou sem conseguir usar nenhuma
ferramenta (ler arquivo, rodar comando) enquanto a sessão principal
estava com o modo automático ligado -- reproduzido de forma
independente dentro desta mesma sessão, mais de uma vez, incluindo um
caso em que um comando de teste contendo um "git commit" real disparou
o gancho de revisão de commit (ainda ativo, rodando a partir da pasta
principal do repositório) e ele bloqueou alegando falta de acesso a
ferramenta.

*Em detalhe técnico:* a documentação oficial confirma que um gancho
"agent" herda o modo de permissão da sessão que o chamou, sem campo de
configuração pra escolher um modo próprio -- se a sessão está no modo
automático, o gancho também fica. Duas checagens do fim da resposta
continuaram retornando mensagem de "modo sem perguntar bloqueou acesso
necessário" mesmo depois da correção de formato, confirmando que o
defeito tem duas causas independentes, não uma só. Ver
[decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>);
pendência de confirmar o comportamento com o modo automático desligado
em [tasks.md](tasks.md).

### 2026-08-28-checagem-mecanica-de-documentacao-antes-do-teste-tinha-dois-defeitos

**Confirmado por:** teste ao vivo.

*Em resumo:* o script novo que substitui o gancho "agent" de revisão
de início do teste no preview (`pre_preview_check.sh`) tinha dois
defeitos, achados só ao testar o código novo: usava `git diff`, que não
lista arquivo nunca registrado no controle de versão (só modificado),
deixando passar um módulo inteiro novo sem documentação; e não excluía
`docs/`/`schemas/`/`decisions/` do que conta como "código", fazendo a
própria edição do documento de conceito de um módulo disparar a
checagem contra si mesma.

*Em detalhe técnico:* corrigido trocando `git diff --name-only` por
`git status --porcelain --untracked-files=all` (cobre modificado e
novo na mesma chamada) e acrescentando o mesmo filtro
`/docs/|/schemas/|/decisions/` que `IS_CODE`, em `pre_edit_safety.sh`
item 5, já usava. Testado isoladamente: módulo com código novo
(nunca registrado) e sem documentação bloqueou; o mesmo módulo com o
documento de conceito tocado na mesma sessão liberou; módulo só com o
documento de conceito alterado, sem nenhum código, não bloqueou (não
há código exigindo documentação).

### 2026-08-28-item-16-tinha-conflito-de-opcao-do-grep-e-problema-de-locale

**Confirmado por:** teste ao vivo.

*Em resumo:* a checagem mecânica nova de tom pessoal (`pre_edit_safety.sh`,
item 16) não disparava nunca, por dois motivos empilhados: a chamada
combinava as opções `-E` e `-P` do `grep` ao mesmo tempo (`grep` recusa
essa combinação com erro); corrigido para `-P` sozinho, o padrão com
caractere acentuado (`[aá]`) ainda falhava, porque `-P` exige um
ambiente de idioneo (`locale`) UTF-8, ausente neste ambiente.

*Em detalhe técnico:* corrigido trocando pra `grep -E` (sem `-P`),
suficiente pro padrão usado (não precisa de nenhum recurso exclusivo
de `-P`) -- mesma família de problema já registrada em
[pitfalls.md](<pitfalls.md#2026-08-28-grep-p-exige-locale-utf-8-neste-ambiente>).
Testado isoladamente depois da correção: frase com tom pessoal
bloqueou; a mesma frase, depois de confirmada, liberou; frase sem tom
pessoal não bloqueou.

### 2026-08-29-sessionstart-ainda-reseta-a-ficha-no-evento-resume

**Confirmado por:** teste ao vivo.

*Em resumo:* a correção de 28-08-2026 (ver
[findings.md](<#2026-08-28-sessionstart-sem-matcher-reseta-a-ficha-na-compactacao>))
tirou o evento `compact` do gatilho que apaga a ficha, mas deixou o
evento `resume` -- e esse evento dispara sozinho, várias vezes por
hora, neste ambiente (extensão de VSCode/Claude Agent SDK), sem
nenhuma ação deliberada de quem conduz a sessão. Efeito prático igual
ao defeito já corrigido: a leitura manual obrigatória, já satisfeita
minutos antes, reaparece como bloqueio no meio do trabalho.

*Em detalhe técnico:* reproduzido ao vivo, com hora exata: os seis
documentos manuais obrigatórios foram lidos por completo às 18:46:09
a 18:46:13 (29-08-2026); `.claude/hooks/state/arquivo/
20260829T184953Z-read-log.txt` (diário arquivado por
`session_start_reset.sh`) contém exatamente essas seis leituras,
arquivadas -- ou seja, removidas do registro ativo -- às 18:49:53, três
minutos depois, sem nenhum comando `/clear` nem reinício manual da
sessão nesse meio-tempo. A tentativa seguinte de usar qualquer
ferramenta (`EnterWorktree`) bloqueou, `pre_mandatory_reading_guard.sh`
apontando o primeiro documento como não lido. Consulta à documentação
oficial (`code.claude.com/docs/en/hooks`) descreve `resume` como
disparado só por retomada explícita (`--resume`/`--continue`), não
sozinho no meio de uma sessão -- não bate com o comportamento
observado neste ambiente específico (ver
[analysis.md](<analysis.md#2026-08-29-relatorio-de-outra-sessao-e-reset-da-ficha-no-evento-resume>)
pro raciocínio completo). Corrigido separando o evento `resume` do
bloco que roda `session_start_reset.sh` em `.claude/settings.json` --
`session_start_import_check.sh` (checagem que só lê, nunca apaga nada)
continua rodando em `resume`. Ver
[decisions/0015](<../decisions/0015-sessionstart-nao-reseta-mais-a-ficha-no-evento-resume-e-janela-de-frescor-maior.md>).

### 2026-08-29-autorizo-trava-disparado-por-reticencias-em-narrativa

**Confirmado por:** teste ao vivo.

*Em resumo:* a correção de 28-08-2026 contra citação do placeholder
`<motivo>` (ver
[findings.md](<#2026-08-28-autorizo-trava-disparado-por-texto-de-exemplo-citado>))
não cobria uma variante real: uma mensagem contando, em prosa, o que
aconteceu numa sessão anterior ("...só desbloqueou quando você mesmo
escreveu AUTORIZO-TRAVA: ....") também registrava autorização de
verdade -- o "motivo" capturado era só reticências, seguido do resto
da frase da própria narrativa, sem nenhuma decisão real de quem estava
conduzindo a sessão naquele momento.

*Em detalhe técnico:* reproduzido ao vivo -- uma mensagem legítima,
descrevendo um relato recebido de outra sessão, registrou autorização
sem intenção nenhuma de autorizar algo na hora. Corrigido em
`user_prompt_submit.sh`: o texto imediatamente depois de
"AUTORIZO-TRAVA:" também é rejeitado quando começa com duas ou mais
reticências (`..`), mesmo princípio já usado pro placeholder `<motivo>`
(checar só o início do texto capturado, não o texto inteiro -- o resto
da frase, contando a história, quase sempre tem conteúdo real, então
checar "existe alguma letra em algum lugar" não bastava; testado
isoladamente e confirmado que essa primeira tentativa passava batido
antes da correção final). Testado isoladamente, cinco casos: citação
com reticências não autoriza; placeholder `<motivo>` continua sem
autorizar (regressão); motivo real autoriza normalmente; motivo
começando com `<` mas com conteúdo real continua autorizando
(regressão do achado de 28-08-2026); um único ponto no início não
bloqueia por engano. Ver
[decisions/0016](<../decisions/0016-autorizo-trava-rejeita-reticencias-sem-motivo-real.md>).

### 2026-08-29-frase-de-confirmacao-exigia-pontuacao-exata

**Confirmado por:** teste ao vivo.

*Em resumo:* as cinco frases de confirmação pontual (ex.: "commit
revisado, confirmado") exigiam a vírgula exata pra bater com o texto
digitado -- uma tentativa real, sem essa vírgula, não destravava
nada, sem nenhum aviso do motivo.

*Em detalhe técnico:* reproduzido ao vivo -- corrigido em
`user_prompt_submit.sh`, decisão registrada em
[decisions/0018](<../decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md>).
Testado isoladamente: frase sem vírgula passa a confirmar; frase com
vírgula continua confirmando (regressão); frase totalmente diferente
continua sem confirmar; `AUTORIZO-TRAVA` continua exigindo o
dois-pontos, sem regressão.

### 2026-08-28-frase-de-confirmacao-cadastrada-mas-nunca-usada

**Confirmado por:** leitura de código.

*Em resumo:* a frase "preview pronto pra testar, confirmado" foi
cadastrada na tabela de confirmações de `user_prompt_submit.sh`, mas
nenhum script chegou a checá-la -- sobra de um desenho inicial trocado
no meio da implementação, sem efeito nenhum, achada só numa auditoria
pedida explicitamente sobre o próprio trabalho desta rodada.

*Em detalhe técnico:* removida a linha da tabela. As outras cinco
frases da mesma tabela (`no-finding`, `no-adr`, `tom-impessoal`,
`sem-duplicacao`, `commit-revisado`) confirmadas, uma a uma, como
realmente lidas por `confirmation_confirmed` em `pre_edit_safety.sh`
ou `pre_commit_hygiene.sh`.

### 2026-08-29-pre-commit-nunca-detectava-versao-subida-em-documento-so-com-changelog

**Confirmado por:** teste ao vivo.

*Em resumo:* o gancho nativo do git `scripts/hooks/pre-commit` --
fora de `.claude/hooks/`, escrito antes deste módulo existir -- nunca
reconhecia uma subida de versão de verdade em documento que não tem
tabela de cabeçalho "Campo | Valor" (caso de `MANUAL.md`), só a tabela
"Controle de versão". Um documento assim, mesmo subindo a versão
corretamente, ficava bloqueado pra sempre nesse gancho.

*Em detalhe técnico:* achado tentando commitar `MANUAL.md` e
`FRASES-DE-CONFIRMACAO.md` (documento novo) nesta mesma rodada.
Correção, alternativas descartadas e bateria de teste completas em
[decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>).

### 2026-09-07-cadeia-do-stop-reavalia-a-sessao-inteira-a-cada-tentativa-sem-registrar-resposta-anterior

**Confirmado por:** teste ao vivo.

*Em resumo:* os quatro ganchos do evento `Stop` (checagem mecânica,
dois julgamentos por IA, checagem de idioma/termo técnico/emoji)
parecem reavaliar a sessão inteira do zero a cada vez que o Claude
tenta encerrar a resposta -- inclusive quando a resposta já responde,
de forma completa, uma pergunta de julgamento levantada pelo gancho
anterior. Em vez de reconhecer a resposta nova, o gancho seguinte
devolveu, de novo, uma pergunta quase idêntica à já respondida,
gerando um ciclo de várias respostas seguidas sem nenhuma mensagem
nova de verdade da pessoa aparecendo no meio.

*Em detalhe técnico:* observado numa sessão de recuperação do próprio
módulo de conformidade (arquivos restaurados do histórico do git,
depois removidos por engano do repositório remoto -- ver
[pitfalls.md](<pitfalls.md#2026-09-07-arquivos-do-modulo-somem-do-disco-junto-com-a-remocao-do-remoto>)).
Depois de uma resposta que respondia, por extenso, a pergunta "qual
era a intenção da autorização AUTORIZO-TRAVA", o gancho de julgamento
seguinte devolveu a mesma pergunta ("qual era a intenção precisa da
autorização"), sem nenhuma indicação de ter considerado a resposta já
dada. Um dos fatos cobrados por esse mesmo gancho ("nenhum commit foi
realizado nesta sessão") nunca pode ser satisfeito neste módulo
específico -- os arquivos de `modulos/conformidade/` são, de
propósito, excluídos do controle de versão (ver `.gitignore`), então
"nenhum commit" aqui é o comportamento correto, não indício de
trabalho incompleto; o gancho não distingue os dois casos. Efeito
prático: uma tarefa que legitimamente pausa pra esperar decisão da
pessoa (comportamento pedido explicitamente nesta mesma sessão, ver
pendência "Avisar sempre que um gancho parar o Claude" em
[tasks.md](<tasks.md#em-aberto>)) pode ficar presa nesse ciclo em vez
de chegar até a pessoa. Relacionado diretamente à pendência de
melhorar o `AUTORIZO-TRAVA` -- a mesma cadeia de ganchos que motivou
aquela pendência também não tem, hoje, um jeito confiável de saber
que já entregou a pergunta e está de fato esperando resposta humana,
em vez de continuar sozinha.

### 2026-09-08-lista-de-leitura-obrigatoria-escrita-direto-no-codigo

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* `MANUAL_MANDATORY_DOCS` (`lib/common.sh`) e `IMPORTS`
(`session_start_import_check.sh`) continham nome de arquivo escrito à
mão. Corrigido -- ver
[decisions/0028](<../decisions/0028-lista-de-leitura-obrigatoria-lida-do-arquivo-de-instrucoes.md>).

*Em detalhe técnico:* `mandatory_reading_doc_paths` testada ao vivo
contra o `CLAUDE.md` real deste projeto -- as 22 entradas resolvidas
certinho, caminho completo no mesmo estilo do resto do sistema,
incluindo os quatro arquivos "README.md" citados em pastas diferentes,
cada um distinto dos outros três.

### 2026-09-08-caminho-de-worktree-a-ligar-escrito-direto-no-codigo

**Confirmado por:** leitura de código.

*Em resumo:* `WORKTREE_LINK_PATHS` (`lib/common.sh`) tinha
`"modulos/conformidade"` escrito à mão -- supunha que todo projeto
hospedeiro guarda o clone deste módulo exatamente nesse caminho.
Corrigido: a mesma pasta que uma worktree nova precisa enxergar por
atalho passa a vir de `internal_tooling_paths` (já lida do
`.gitignore` do projeto hospedeiro), filtrada só pras entradas que são
pasta de verdade (atalho de pasta do Windows não serve pra um arquivo
único).

### 2026-09-08-negacao-de-cat-quebrou-checagem-de-autorizacao-nos-ganchos-de-ia

**Confirmado por:** teste ao vivo.

*Em resumo:* os três pontos deste módulo que usam uma segunda
inteligência artificial pra julgar ficaram incapazes de checar
`AUTORIZO-TRAVA` depois da negação de `cat` (decisions/0024, mesma
sessão) -- a própria instrução deles usava `cat` pra isso. Corrigido
-- ver [decisions/0030](<../decisions/0030-ganchos-de-ia-usam-read-em-vez-de-cat-pra-checar-autorizacao.md>).

*Em detalhe técnico:* reproduzido ao vivo -- edição de documento
bloqueada pelo julgamento C (conteúdo duplicado) mesmo depois de
`AUTORIZO-TRAVA` digitado de verdade, várias vezes seguidas.

### 2026-09-09-bloqueio-do-evento-stop-repetia-sem-fim-esperando-a-pessoa

**Confirmado por:** teste ao vivo.

*Em resumo:* um bloqueio do evento `Stop` cuja resposta só a pessoa
conduzindo a sessão sabia (autorização pendente, pergunta de
julgamento) se repetia sem parar, gerando resposta atrás de resposta,
enquanto ela não respondia -- nunca ficava genuinamente parado,
esperando. Corrigido -- ver
[decisions/0033](<../decisions/0033-bloqueio-que-so-a-pessoa-resolve-pergunta-uma-vez-so.md>).

*Em detalhe técnico:* reproduzido ao vivo, dezenas de vezes seguidas
na mesma sessão -- cada resposta mínima ("sem instrução nova")
disparava o mesmo bloqueio de novo, sem nenhuma mensagem real da
pessoa no meio.

### 2026-09-10-copias-fisicas-entre-modulo-e-raiz-nunca-recebiam-correcao

**Confirmado por:** teste ao vivo.

*Em resumo:* toda correção feita neste módulo ao longo de uma sessão
inteira, incluindo o mecanismo de pergunta feita uma vez só
(decisions/0033), nunca chegou a valer de verdade -- porque só a cópia
dentro de `modulos/conformidade/` foi editada, nunca o arquivo real que
o Claude Code lê na raiz do projeto hospedeiro
(`.claude/settings.json`). Investigando o alcance, o mesmo problema
apareceu em mais quatro pontos (`.claude/skills/revisar-pr`,
`.github/pull_request_template.md`, `.vale.ini`/`.vale/styles`,
`scripts/`) -- todos cópia física separada entre módulo e raiz, ao
contrário de `.claude/hooks/`/`.claude/agents/` (atalho de pasta de
verdade, decisions/0025). Corrigido -- ver
[decisions/0034](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>).

*Em detalhe técnico:* `diff`/`cmp` entre cada par de arquivos confirmou
divergência real em todos os seis itens (o de `settings.json` era o
mais grave: ainda usava `cat` em vez da ferramenta Read, decisions/0030,
e não tinha o mecanismo de decisions/0033). Link simbólico de arquivo
testado ao vivo, falhou por exigir privilégio de administrador (erro
`NewItemSymbolicLinkElevationRequired`); hard link testado ao vivo,
funcionou tecnicamente mas descartado por risco de quebra silenciosa
em atualização do repositório do módulo; atalho de pasta inteira pra
`.github/`/`scripts/`/`.claude/skills/` descartado por tirar do
projeto hospedeiro a liberdade de conteúdo próprio nessas pastas -- ver
decisions/0034 pro raciocínio completo.

### 2026-09-10-vigia-auditor-preso-em-cascata-de-leitura-obrigatoria

**Confirmado por:** teste ao vivo.

*Em resumo:* o vigia auditor do evento `Stop` (segunda inteligência
artificial, sem nenhuma leitura prévia registrada) travou tentando ler
o `CLAUDE.md` do projeto hospedeiro e a transcrição da sessão, porque
os dois estavam sujeitos à mesma exigência de leitura obrigatória
pensada pra sessão principal -- satisfazendo só mais um item da lista
por chamada, numa lista longa o bastante pra parecer sem fim. Corrigido
-- ver
[decisions/0035](<../decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md>).

*Em detalhe técnico:* reproduzido ao vivo, várias chamadas seguidas do
mesmo vigia, cada uma bloqueada exigindo o próximo documento da lista.

### 2026-09-10-pre-git-rules-bloqueia-commit-legitimo-com-cwd-desatualizado

**Confirmado por:** teste ao vivo.

*Em resumo:* reproduzido de propósito um relato de outra sessão, nunca
antes confirmado: `pre_git_rules.sh` bloqueia um commit legítimo, numa
branch de tarefa, achando que a branch ativa é `develop`. Causa: o
campo "pasta atual" que o Claude Code entrega ao gancho não acompanha
um `cd` escrito dentro do próprio comando -- só a ferramenta
`EnterWorktree` move a sessão de verdade. Sem correção de código --
comportamento correto do gancho, dado um jeito de trabalhar (`cd`
manual) que este projeto já não recomenda. Ver
[pitfalls.md](<pitfalls.md#2026-09-10-cwd-do-gancho-nao-acompanha-cd-dentro-do-proprio-comando>).

*Em detalhe técnico:* worktree de tarefa criada com `git worktree add`
(fora de `EnterWorktree`, de propósito, pra manter a sessão na pasta
principal); commit tentado com `cd <worktree> && git commit ...` num
comando só -- bloqueado, mensagem "commit direto em develop/main",
mesmo a branch de destino real sendo a da worktree. Worktree e branch
de teste removidas depois, sem deixar rastro.

### 2026-09-10-git-rev-parse-acha-raiz-do-proprio-repositorio-nao-do-hospedeiro

**Confirmado por:** teste ao vivo.

*Em resumo:* `git rev-parse --show-toplevel`, rodado de dentro da
pasta deste projeto pra tentar descobrir a raiz do projeto hospedeiro,
acha a raiz DESTE projeto -- porque ele tem repositório git próprio,
separado. Descartado como forma de detectar a raiz hospedeira; ver
[decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>)
pra alternativa escolhida (`$(pwd)` no momento da instalação, rodada
da raiz hospedeira).

*Em detalhe técnico:* achado escrevendo `scripts/instalar.sh` --
`RAIZ_DIR="$(git -C "$MODULO_DIR" rev-parse --show-toplevel)"`
devolvia o caminho da própria pasta deste projeto, não o do projeto
hospedeiro que a contém, confirmado ao comparar os dois caminhos
diretamente.

### 2026-09-10-comentarios-de-scripts-hooks-pre-commit-citavam-caminho-do-projeto-hospedeiro

**Confirmado por:** leitura de código.

*Em resumo:* a checagem de versão em `scripts/hooks/pre-commit` já era
genérica (nenhum caminho específico embutido na lógica), mas os
comentários citavam exemplos do projeto onde este projeto foi usado
pela primeira vez (`modulos/_template/`, `docs/docs-VMODEL-visao-geral/`,
arquivos específicos de outro módulo) -- generalizados, sem citar
nenhum caminho de projeto específico.

*Em detalhe técnico:* reproduzido ao vivo, várias chamadas seguidas do
mesmo vigia, cada uma bloqueada exigindo o próximo documento da lista.

### 2026-09-08-isencao-de-leitura-obrigatoria-nao-normalizava-barra-invertida

**Confirmado por:** teste ao vivo.

*Em resumo:* a isenção de leitura obrigatória pra arquivo/comando
dentro da ferramenta interna (`command_touches_internal_tooling`,
consultada por `pre_mandatory_reading_guard.sh`) comparava o caminho
recebido pela ferramenta sem normalizar barra invertida do Windows --
`Read`/`Write`/`Edit` chegam com barra invertida (`H:\...\modulos\
conformidade\...`), mas a lista lida do `.gitignore` usa barra normal.
A isenção nunca batia pra essas três ferramentas, bloqueando o próprio
módulo que deveria estar isento -- só `Bash` escapava do defeito, e só
quando o comando digitado já usava barra normal.

*Em detalhe técnico:* reproduzido ao vivo -- `Read` de um arquivo
dentro de `modulos/conformidade/` bloqueado, exigindo a leitura manual
obrigatória do projeto hospedeiro (sem relação com este módulo).
Corrigido em `pre_mandatory_reading_guard.sh`: `ALVO_FERRAMENTA` passa
por `normalize_path()` antes da comparação. Segundo ponto corrigido no
mesmo trabalho: a isenção saía do script inteiro (`exit 0`) assim que
reconhecia um caminho da ferramenta interna -- isso também pulava, por
engano, a checagem de frescor de leitura parcial (ver
[decisions/0023](<../decisions/0023-frescor-por-tokens-estimados-substitui-janela-por-numero-de-acoes.md>)),
que deve valer sem exceção nenhuma, inclusive dentro deste módulo. A
isenção passa a valer só pra exigência de leitura obrigatória do
projeto hospedeiro, nunca pra regra geral de frescor.

### 2026-12-19-chave-de-frescor-por-basename-vazava-entre-escopos-diferentes

**Confirmado por:** leitura de código.

*Em resumo:* a chave usada pra registrar "este arquivo foi lido por
completo" guardava só o nome do arquivo (`basename`), sem a pasta --
dois arquivos de mesmo nome, em escopos (pastas) diferentes do mesmo
projeto hospedeiro, "emprestavam" frescor um pro outro: ler um contava,
por engano, como se o outro também tivesse acabado de ser lido.

*Em detalhe técnico:* achado ao desenhar a chave de dependência entre
artefatos (peça 2, `artefato_pai_nao_fresco`, `lib/convencao.sh`), que
precisa resolver, por template de caminho, qual arquivo concreto conta
como "o pai" de cada escopo -- duas instâncias do mesmo template (ex.:
dois módulos diferentes, cada um com um artefato de mesmo nome de
arquivo) resolvem pra caminhos concretos distintos, mas a chave de
frescor por `basename`, já existente antes desta rodada, não distingue
os dois. Corrigido em duas pontas: `post_read_track.sh` para de gravar
a chave `leitura.$(path_key "$(basename ...)")`/
`leitura_bytes.$(path_key "$(basename ...)")` -- as duas linhas por
`basename` removidas, nenhum leitor interno dependia delas sozinho; só
a chave por caminho completo (absoluto, já existente, usada pela
releitura do próprio arquivo editado) sobrevive, mais uma segunda
chave nova, pelo caminho relativo à raiz do projeto/worktree (o mesmo
formato que todo template de artefato usa pra resolver caminho
concreto) -- sem essa segunda chave, `artefato_pai_nao_fresco` nunca
encontraria a leitura de um documento-pai resolvido por template. A
checagem de citação solta por nome de arquivo (item 4 antigo de
`pre_edit_safety.sh`, que também comparava só por nome) deixa de
existir como mecanismo universal na mesma rodada -- ver
[decisions/0040](<../decisions/0040-motor-de-artefatos-com-template-de-caminho-e-dependencia.md>).

### 2026-12-19-portao-geral-de-autorizo-trava-pulava-checagens-absolutas-na-edicao

**Confirmado por:** teste integrado (duas estruturas de projeto hospedeiro distintas).

*Em resumo:* na segurança de edição (`Write`/`Edit`), a checagem geral
de `AUTORIZO-TRAVA` (um `exit 0` só, no topo da seção) saía antes mesmo
de chegar nas checagens marcadas "sem exceção, não é autorizável" --
emoji, padrão com `absoluto=sim`, e ponteiro-só-aponta em modo
bloqueio. Qualquer `AUTORIZO-TRAVA` ativo bloqueava TUDO nessa seção,
inclusive o que nunca deveria ser liberável.

*Em detalhe técnico:* bug pré-existente, não introduzido por esta
rodada -- confirmado presente no `pre_edit_safety.sh` já commitado (a
mesma ordem de checagens, com o mesmo `exit 0` cedo demais). A seção
equivalente de higiene de commit (`pre_commit_hygiene.sh`, hoje seção
3 de `dispatch_pretooluse.sh`) sempre teve a ordem certa -- checagens
absolutas (padrão, emoji) antes do `exit 0` geral -- confirmando que a
seção de edição divergia por engano, não por design. Revelado só agora
porque o teste integrado que exercitaria isso (duas estruturas de
projeto fabricadas, chamando os ganchos reais com JSON de entrada
real) nunca tinha rodado de ponta a ponta antes desta rodada -- tinha
um bug de harness separado (variáveis exportadas dentro de uma função
chamada via `$(...)`, perdidas ao sair da subshell) que mascarava
qualquer asserção real. Em `dispatch_pretooluse.sh`, os itens 9
(emoji), 10/11 (padrão) e 17 (ponteiro-só-aponta) rodam antes do
`exit 0` geral, de propósito -- nenhum pode depender de uma trava
geral que, quando ativa, pularia tudo que vem depois dela. O modo
"julgamento" do item 17 (que defere a um portão, overridable) checa
`is_authorized` explicitamente, por não poder depender de posição
relativa a um `exit 0` geral que agora vem depois dos itens absolutos.

### 2026-12-19-ganchos-agent-citavam-caminho-fixo-de-instalacao-do-proprio-modulo

**Confirmado por:** leitura de código.

*Em resumo:* os quatro ganchos tipo `agent` (um em `PreToolUse`, três
em `Stop`) se autorreferenciavam como `modulos/conformidade/decisions/0014`
e `modulos/conformidade/docs/concept.md` -- presumindo que este módulo
sempre fica instalado em `modulos/conformidade/`, dentro do projeto
hospedeiro. [decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>)
já tinha decidido o oposto (localização de instalação livre, gravada em
`.claude/conformidade-caminho`) -- divergência pré-existente, não
introduzida pela rodada de hoje, só revelada ao revisar os quatro
prompts por completo.

*Em detalhe técnico:* corrigido junto com
[decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>)
-- as quatro menções trocadas por referência sem caminho fixo ("achado
já registrado nas decisões deste módulo"), já que servem só de
justificativa pro formato de resposta exigido, nunca de instrução pro
gancho navegar até lá.

### 2026-12-19-hardcode-de-develop-main-ia-muito-alem-do-lembrete-de-sessionstart

**Confirmado por:** leitura de código.

*Em resumo:* o achado que motivou a pendência original (lembrete do
evento `SessionStart` citando `develop`/`main`/`CLAUDE.md` por nome
fixo) era só a ponta visível -- grep completo por `\bdevelop\b`/
`\bmain\b`/`CLAUDE\.md` em todo `.claude/hooks/*.sh`,
`.claude/settings.json` e `scripts/hooks/*` encontrou o mesmo problema
em mais oito arquivos: `dispatch_pretooluse.sh` (seção 3b inteira --
regras de git), `dispatch_posttooluse.sh` (lembrete de pós-merge),
`user_prompt_submit.sh` (a própria frase de autorização,
`AUTORIZO-SOBRESCREVER-DEVELOP-OU-MAIN`), `statusline.sh`,
`stop_fact_check.sh`, `worktree_create_setup.sh`,
`post_enterworktree_fix.sh`, e os dois hooks nativos do git
`scripts/hooks/pre-push`/`pre-rebase`. `concept.md` e `COMO-USAR.md`
(este próprio módulo, não um arquivo de projeto hospedeiro) também
citavam `CLAUDE.md` como exemplo do arquivo de instruções, em vários
pontos da prosa.

*Em detalhe técnico:* corrigido junto com
[decisions/0053](<../decisions/0053-branch-protegida-por-papel-substitui-nome-fixo.md>)
-- nova peça (`branch-protegida:`, por papel) substitui todo nome
fixo encontrado. Pontos que ficaram de fora, de propósito, por serem
comentário explicando histórico/contexto (nunca comportamento nem
mensagem voltada a quem usa o módulo): `FRASES-DE-CONFIRMACAO.md`
ainda cita `pre_git_rules.sh` por nome em duas linhas da tabela (esse
arquivo não existe mais desde decisions/0050, virou seção de
`dispatch_pretooluse.sh`) -- staleness pré-existente, não introduzida
nem corrigida nesta rodada, fora do escopo de agnosticismo de nome de
projeto (é sobre nome de ARQUIVO DO PRÓPRIO MÓDULO desatualizado, não
sobre nome de projeto hospedeiro).

### 2026-12-21-duas-versoes-paralelas-do-modulo-sem-referencia-uma-a-outra

**Confirmado por:** leitura de código.

*Em resumo:* o módulo estava em duas versões paralelas, nenhuma
juntada na versão principal: uma em uso pelo projeto de origem, outra
numa pasta de trabalho separada. Nenhuma citava a outra, e as duas
usavam os mesmos números de decisão (0039 a 0041) pra coisas
diferentes.

*Em detalhe técnico:* `generaliza-projeto-hospedeiro` (um commit,
21-12-2026) e `convencao-generica-peca-projeto` (sete commits, 19 e
20-12-2026), as duas a partir de `ab05cdd`. `lib/convencao.sh` quase
idêntico nas duas (só o nome da variável do projeto hospedeiro
mudava); a primeira ligava só parte das peças aos scripts e mantinha
regras de um projeto específico fixas no código. Nenhum processo nem
sessão usava a pasta da segunda no momento da conferência. Juntadas
por [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>).

### 2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo

**Confirmado por:** teste ao vivo.

*Em resumo:* os verificadores tipo `agent` do fim da resposta não
conseguiam abrir arquivo nem rodar comando: as travas do próprio
módulo (leitura obrigatória, regras de git) tratavam cada verificador
como uma sessão que ainda não tinha lido nada.

*Em detalhe técnico:* respostas reais dos verificadores, numa sessão
do projeto de origem, citando `pre_mandatory_reading_guard.sh` ("o
Bash está travado pelo guarda de leitura obrigatória") e
`pre_git_rules.sh` (comandos `git status`/`log`/`branch`/
`worktree list` barrados como reescrita de histórico). Cada
verificador ganha uma pasta de sessão própria em
`.claude/hooks/state/sessions/`, sem nenhuma leitura registrada --
mesmo com a sessão principal já tendo feito toda a leitura
obrigatória. O limite antes registrado em `concept.md` (acesso a
ferramenta perdido no modo automático) pode ter tido essa mesma causa;
não confirmado. Pendência em [tasks.md](tasks.md).

### 2026-12-21-frescor-por-tamanho-do-arquivo-da-conversa-expira-cedo-demais

**Confirmado por:** teste ao vivo.

*Em resumo:* a trava de leitura obrigatória exigiu reler os documentos
da lista duas vezes na mesma conversa, poucos passos depois de cada
leitura completa.

*Em detalhe técnico:* o frescor
([decisions/0023](<../decisions/0023-frescor-por-tokens-estimados-substitui-janela-por-numero-de-acoes.md>))
compara o crescimento do arquivo de transcrição (bytes ÷ 4) com 150
mil tokens. Esse arquivo guarda cada resultado de ferramenta mais de
uma vez, com metadados e escape de texto, e cresce várias vezes mais
rápido que o contexto real da conversa -- a leitura vence muito antes
do volume que a regra pretende medir. Critério novo pendente, a ser
decidido com quem conduz o trabalho -- ver [tasks.md](tasks.md).

### 2026-12-21-antes-de-remover-worktree-nunca-rodava-no-projeto-de-origem

**Confirmado por:** leitura de código.

*Em resumo:* o comando de parar o processo de fundo do Gradle antes de
remover uma pasta de trabalho nunca rodava no projeto de origem: o
código procurava o arquivo na raiz da pasta, e lá ele não existe.

*Em detalhe técnico:* `worktree_remove_cleanup.sh` e a seção 3b de
`dispatch_pretooluse.sh` checavam `<worktree>/gradlew`; no projeto de
origem o arquivo fica numa subpasta de módulo. Com a regra declarada
pelo projeto (`worktree: antes-de-remover se-existir=<caminho>`,
[decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>)),
o caminho certo passa a ser dele.

### 2026-12-21-trava-de-git-e-de-pr-liam-o-comando-inteiro-como-um-texto-so

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* a trava de reescrita de histórico procurava a opção `-f`
em qualquer ponto do comando, de qualquer programa. Um comando que só
olhava o estado do repositório foi barrado como se reescrevesse
histórico, por terminar com `test -f CLAUDE.md`. É a causa dos
comandos `git status`/`log` barrados registrados em
[2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo](#2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo).

*Em detalhe técnico:* comando barrado numa sessão do projeto de
origem, na branch `develop` (protegida):
`ls -la && git status --short | head -50 && git log --oneline -5 && git branch --show-current && git worktree list && (test -f CLAUDE.md && wc -l CLAUDE.md)`.
A expressão de `IS_REWRITE` (seção 3b de `dispatch_pretooluse.sh`)
terminava em `[[:space:]]-f([[:space:]]|$)` e casava o ` -f ` de
`test -f`; repetido isolado com o mesmo comando. A mesma expressão
casava `rebase` em `git log --grep=rebase` e não casava
`git push origin main --force` (opção depois do destino). A seção 3c
tratava como abertura de PR qualquer texto contendo `gh pr create`,
inclusive `echo "gh pr create"`, confirmado pelo despachante inteiro
num projeto de teste. Resolvido por
[decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>).

### 2026-12-21-entrega-com-repositorio-limpo-disparava-por-palavra-comum

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* a exigência de repositório limpo na entrega era
reconhecida por palavras comuns na resposta da IA. Disparou numa
resposta que não anunciava entrega nenhuma e cobrou arquivos soltos
que já existiam antes da sessão.

*Em detalhe técnico:* o gatilho `pronto|conclu[ií]d|finalizad`, sem
diferenciar maiúscula, casou "já chega pronto pra ele" (sentido de "já
vem preparado") numa resposta de uma sessão do projeto de origem, em
21-12-2026, e listou como sujeira `IDEA`, `RASTREIO/`,
`problemas-ganchos.md` e outros arquivos soltos da pasta principal. A
mesma resposta, contra o código atual (padrão declarado,
`superficie=resposta`, `valor=@git-status-limpo`), continua barrando
-- conferido isolado; "Isso não está concluído ainda" também barra. A
lista nasceu no código do módulo e foi só transferida pra declaração
do projeto por
[decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>).
Na superfície `comando`, `CONVENCAO_CWD` nunca era definido. Resolvido
por
[decisions/0063](<../decisions/0063-entrega-no-pr-com-etiqueta-e-pasta-limpa.md>).

### 2026-12-21-trava-de-versao-exigia-versao-nova-dentro-da-mesma-tarefa

**Confirmado por:** leitura de código.

*Em resumo:* a trava de versão do commit pedia versão nova toda vez
que um documento já salvo mudava, mesmo dentro da mesma tarefa. Ela
exigia o contrário do julgador de edição do projeto de origem, que
barra versão subindo sem tarefa nova.

*Em detalhe técnico:* `scripts/hooks/pre-commit` comparava o conteúdo
que vai pro commit com `HEAD`: documento ausente em `HEAD` era pulado
(só no primeiro commit dele), e qualquer mudança seguinte sem linha de
versão nova no próprio diff barrava. Repositório de teste: ajuste
depois de a tarefa já ter subido a versão, ajuste em documento nascido
na tarefa e ajuste depois de um rebase -- os três barrados por essa
versão do gancho. Resolvido por
[decisions/0064](<../decisions/0064-versao-sobe-uma-vez-por-tarefa.md>).

### 2026-12-21-revisores-usavam-a-branch-padrao-do-remoto-como-base

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* os revisores descobriam a branch de comparação pela
branch padrão do remoto. No projeto de origem, ela aponta pra uma
branch de tarefa antiga, não pra branch de integração. Os revisores
também só enxergavam o que já estava em commit.

*Em detalhe técnico:* `git symbolic-ref --short refs/remotes/origin/HEAD`,
no projeto de origem, em 21-12-2026, devolve
`origin/formalizar-versao-templates`; a branch de integração declarada
é outra. `/revisar-pr` e os quatro revisores usavam esse valor e
`git diff <base>...HEAD`, que não mostra mudança ainda fora do commit.
Resolvido por
[decisions/0065](<../decisions/0065-revisores-enxergam-o-trabalho-ainda-nao-salvo.md>).

### 2026-12-21-copias-do-modulo-dentro-do-projeto-de-origem-e-revisores-ausentes

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* o projeto de origem chama os ganchos direto da pasta do
módulo, mas ainda guardava seis cópias de arquivos do módulo, uma
delas desatualizada. Os assistentes de revisão e o comando
`/revisar-pr` não existiam nele, embora abrir PR exigisse a revisão.

*Em detalhe técnico:* na raiz do projeto de origem, em 21-12-2026,
fora do controle de versão dele: `configurar-protecao-branch.sh`,
`.vale.ini`, `.vale/`, `.gitattributes` e
`.github/pull_request_template.md`, iguais aos do módulo, e
`FRASES-DE-CONFIRMACAO.md`, diferente (versão anterior). O
`.gitattributes` do módulo só cobre `scripts/`, pasta que o projeto de
origem não tem. Nenhuma pasta `.claude/agents/` nem
`.claude/skills/`, nem no projeto nem na configuração do usuário; a
declaração do projeto tem `pr-exige-revisao: sim`, e a seção 3c de
`dispatch_pretooluse.sh` barra `gh pr create` sem `/revisar-pr`
registrado. `scripts/instalar.sh` e `session_start_sync_modulo.sh`
copiavam esses arquivos pra dentro do projeto. Resolvido por
[decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>).

### 2026-12-21-vigias-do-git-sem-efeito-nas-pastas-de-trabalho-de-tarefa

**Confirmado por:** leitura de código.

*Em resumo:* os vigias do git que protegem as branches declaradas
(antes de enviar e antes de um rebase) deixavam passar, sem aviso,
envio forçado e rebase de branch protegida feitos de dentro de uma
pasta de trabalho de tarefa.

*Em detalhe técnico:* `scripts/hooks/pre-push` e `pre-rebase` buscavam
a biblioteca em `.claude/hooks/lib` do projeto ou pelo marcador
`.claude/conformidade-caminho`. Com o projeto chamando o módulo sem
cópia ([decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>)),
só o marcador acha a biblioteca, e ele só chega a uma pasta de trabalho
nova se o projeto o listar entre os arquivos ligados a ela -- o projeto
de origem não lista. Sem a biblioteca, `branch_e_protegida` não existe
e os dois vigias saem com sucesso. Repetido num projeto de teste
genérico, de dentro de uma pasta de trabalho sem o marcador. Resolvido
por [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>).

### 2026-12-21-modelo-de-pr-com-caminho-fixo-no-codigo

**Confirmado por:** leitura de código.

*Em resumo:* a checagem do corpo do PR tinha o caminho do modelo
escrito no código do módulo, contra a regra de nenhuma opinião de
projeto no código ([concept.md](concept.md)). O modelo era procurado na
pasta de trabalho da tarefa, nunca na pasta principal; sem ele, valia
um modelo guardado dentro do próprio módulo. Nenhum modelo de mensagem
de commit do projeto chegava à IA antes do commit.

*Em detalhe técnico:* seção 3c de `ganchos/antes-da-acao.sh`: o caminho
do modelo era a raiz do repositório da pasta do comando
(`git rev-parse --show-toplevel`) mais um caminho fixo dentro de
`.github/`; sem esse arquivo, o da pasta do módulo. Num projeto que
guarda o modelo só na pasta principal, fora do controle de versão, uma
pasta de trabalho de tarefa nunca tem o arquivo, e a checagem caía
sempre no modelo do módulo. As seções eram reconhecidas pelo início de
linha fixo `## `. Resolvido por
[decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>).

### 2026-12-21-juiz-sem-consulta-no-modo-automatico

**Confirmado por:** teste ao vivo.

*Em resumo:* numa sessão real de um projeto que usa o módulo, em modo
automático, o juiz não conseguia rodar a consulta do módulo em nenhum
momento (edição, commit, fim de resposta): sem o formato da resposta e
sem as perguntas declaradas, julgava pela metade ou bloqueava por falta
de verificação.

*Em detalhe técnico:* `assistentes/juiz.md` mandava chamar
`bash <modulo>/scripts/consulta.sh ...`, e o projeto autorizava
`bash <caminho>/scripts/consulta.sh *`. O verificador de IA da
ferramenta usada nessa sessão só roda comando autorizado de antemão, e
o modo automático dela desliga autorização de interpretador seguido de
curinga -- documentação oficial dela. O
registro de comandos da sessão mostra o juiz tentando outros comandos
(listar pasta, `echo test`) depois da negação. Com a consulta do fim da
resposta autorizada por inteiro, sem curinga, a resposta seguinte
passou pelo juiz sem aviso de comando negado. Resolvido por
[decisions/0071](<../decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md>).

### 2026-12-27-juiz-barrado-ao-ler-as-proprias-instrucoes-pelo-terminal

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* numa sessão real de um projeto que usa o módulo, o juiz
das edições falhou várias vezes: abria as próprias instruções por
comando de terminal, e a trava de leitura obrigatória do próprio módulo
barrava.

*Em detalhe técnico:* o projeto ligava o juiz com a instrução "siga
por inteiro `<modulo>/assistentes/juiz.md`" (`MANUAL.md`, seção 3).
Cada verificador roda numa sessão própria, sem leitura registrada (ver
[2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo](#2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo)).
A seção 1 de `ganchos/antes-da-acao.sh` só deixa passar assistente na
leitura pela ferramenta de leitura ou de busca e nos comandos que são
só `scripts/consulta.sh` ou `scripts/cadeia.sh`
([decisions/0067](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>)):
`cat <modulo>/assistentes/juiz.md` caía na regra da sessão principal e
era barrado com "leitura manual obrigatória ainda não feita", mais o
aviso de contar à pessoa e parar. Reproduzido chamando o gancho como
assistente num projeto de teste com lista de leitura obrigatória:
`cat` barrado (código de saída 2); `consulta.sh formato-do-julgamento`
e a leitura do arquivo pela ferramenta de leitura passam. Causa de
fundo: o gancho não sabia o que um assistente do módulo precisa fazer
-- deixava passar só leitura e qualquer `scripts/consulta.sh`, e
tratava o resto como ação da sessão principal. Resolvido por
[decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>).

### 2026-12-27-juiz-recebia-a-regra-do-projeto-antes-da-propria-lista

**Confirmado por:** teste ao vivo.

*Em resumo:* numa sessão real de um projeto que usa o módulo, o juiz
das edições, já ligado pela consulta das instruções, rodou a consulta
com outro comando junto, foi barrado por uma regra do projeto que
proíbe mostrar arquivo pelo terminal, recebeu a mensagem de que o
bloqueio não se libera e parou, sem conferir a edição.

*Em detalhe técnico:* `ganchos/antes-da-acao.sh` conferia os padrões
declarados pelo projeto (seção 0) antes da lista `pode:` do assistente
do módulo. A consulta sozinha não bate com a regra; ela só bate quando
vem acompanhada de outro comando que mostra conteúdo (por exemplo,
`| head`). Assim, ação fora da lista chegava ao assistente com o motivo
do projeto, que não diz o que ele pode fazer, em vez da mensagem do
módulo, que lista as formas permitidas. A instrução de chamada do
`MANUAL.md` também não dizia que a consulta roda sozinha. Resolvido por
[decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>).

### 2026-12-27-juiz-sem-nome-e-sem-aprovacao-no-modo-automatico

**Confirmado por:** teste ao vivo.

*Em resumo:* numa sessão real, em modo automático, o juiz das edições
falhou de dois jeitos: primeiro tentou abrir o script da consulta
pelo terminal e recebeu só a regra do projeto, que manda parar; depois,
rodando a consulta do jeito certo, teve o comando negado pela
ferramenta de IA.

*Em detalhe técnico:* o juiz é ligado como verificador sem nome, então
o dado `assistente-nome` não chega e o gancho não o reconhecia como
assistente do módulo: a mensagem do módulo, que diz o que fazer, nunca
saía. E a autorização do projeto, `<modulo>/scripts/consulta.sh *`, é
das que a ferramenta desliga em modo automático (caminho de programa
seguido de curinga -- documentação oficial dela); só regra exata
continua valendo, e as consultas com nome de arquivo não têm forma
exata. Resolvido por
[decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>).

### 2026-12-27-juiz-tomava-a-propria-instrucao-como-vinda-dos-dados

**Confirmado por:** teste ao vivo.

*Em resumo:* numa sessão real, o juiz do fim da resposta não rodou a
consulta das próprias instruções: entendeu que a ordem de rodá-la
tinha vindo de dentro dos dados que recebeu (o erro de um gancho, na
última resposta da sessão), e não de quem configurou o projeto, e
julgou por conta própria.

*Em detalhe técnico:* a frase do módulo com a consulta das instruções
saía também em bloqueio da sessão principal; a resposta da sessão
principal citava esse bloqueio, e essa resposta chega ao juiz do fim
da resposta como dado. A instrução de chamada do `MANUAL.md` não dizia
quem é o juiz nem separava a instrução dos dados. Resolvido por
[decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>).

### 2026-12-27-autorizo-trava-liberava-tudo-ate-a-mensagem-seguinte

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* uma liberação com `AUTORIZO-TRAVA` valia pra toda ação
até a mensagem seguinte da pessoa e abria toda trava liberável, de
qualquer tipo -- não só a que tinha barrado.

*Em detalhe técnico:* `mensagem-da-pessoa.sh` gravava a liberação e só
a apagava na mensagem seguinte; cada seção de `antes-da-acao.sh` (e
`fim-da-resposta-fatos.sh`) perguntava só "existe liberação?"
(`is_authorized`) e, se existia, pulava todas as travas liberáveis da
seção. O comentário do próprio gancho dizia que a liberação valia "só
pra tentativa imediata". Relatado pela IA de uma sessão real de um
projeto que usa o módulo, conferido no código e reproduzido num
projeto de teste. Resolvido por
[decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>).

### 2026-12-27-fluxo-sim-so-saia-pela-liberacao-geral

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* ler um artefato `fluxo=sim` era barrado com "precisa
escrever aqui? se sim, escreva antes" -- impossível pra arquivo que já
existe, porque editar exige ter lido. A única saída era a liberação
geral.

*Em detalhe técnico:* a pergunta ficava na seção de leitura
obrigatória de `antes-da-acao.sh`, barrando a própria leitura; a trava
de releitura (seção de segurança de edição) exige leitura completa
antes de editar. Resolvido por
[decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>).

### 2026-12-27-conte-e-pare-sem-trava-depois

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* toda trava mandava a IA contar à pessoa e parar, mas
nada a impedia de seguir com outra ferramenta logo depois; e trava que
só pedia uma leitura também mandava parar.

*Em detalhe técnico:* `block()` (`lib/common.sh`) só escrevia o motivo
e saía com código 2; a ação seguinte, de qualquer tipo, passava pelas
travas de sempre, sem lembrança do bloqueio anterior. O aviso de parar
saía igual pra trava que só a pessoa resolve e pra trava cuja saída é
a IA ler um arquivo. Relatado pela IA de uma sessão real de um projeto
que usa o módulo; conferido no código. Resolvido por
[decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>).

### 2026-12-27-proibir-pelo-nome-do-comando-deixa-outro-comando

**Confirmado por:** leitura de código.

*Em resumo:* padrão que proíbe um comando pelo nome sempre deixa outro
comando que faz o mesmo; o módulo não tinha como o projeto dizer o que
pode rodar no terminal.

*Em detalhe técnico:* os padrões sobre o comando (peça 5,
`superficie=comando`) só barram o que bate com a expressão declarada.
Relatado pela IA de uma sessão real de um projeto que usa o módulo.
Resolvido por
[decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>).

### 2026-12-28-ia-podia-pular-ou-desligar-as-conferencias-do-git

**Confirmado por:** leitura de código.

*Em resumo:* a IA podia pular os vigias do git com `git commit
--no-verify` -- a própria mensagem do vigia de versão sugeria isso pra
ajuste cosmético -- ou desligá-los trocando a configuração que os liga.

*Em detalhe técnico:* nenhuma seção de `antes-da-acao.sh` olhava
`--no-verify`, `-n` no commit, `core.hooksPath` (em `git config`, em
linha com `-c`, ou por variável de ambiente `GIT_CONFIG_*`) nem a
configuração `conformidade.*`, que liga o projeto ao módulo; a mensagem
de `scripts/hooks/pre-commit` terminava com "pule esse commit
específico com git commit --no-verify". Resolvido por
[decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>).

### 2026-12-28-ia-podia-mexer-nas-proprias-regras

**Confirmado por:** leitura de código.

*Em resumo:* nada impedia a IA de editar o arquivo de regras do
projeto, o arquivo que liga a ferramenta de IA aos ganchos ou a pasta
do módulo -- esses caminhos eram até dispensados da leitura
obrigatória.

*Em detalhe técnico:* a única pasta que o módulo protegia de escrita
era a pasta de estado; os caminhos do bloco "Ferramentas internas" do
`.gitignore` do projeto passavam por fora da leitura obrigatória e da
pasta de trabalho de tarefa, sem nenhuma trava de escrita. Comando de
terminal que escrevesse num desses caminhos também passava. Resolvido
por
[decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>).

### 2026-12-28-citacao-de-nome-com-espaco-nunca-se-resolvia

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* um texto que citava um arquivo com espaço no nome (por
exemplo, "3 - especificacao-conceito-geral.md") era barrado por
"citação sem leitura" mesmo depois de o arquivo ser lido por inteiro;
reler não resolvia.

*Em detalhe técnico:* a trava tira o nome citado pela expressão
declarada pelo projeto; uma expressão sem espaço (ou sem letra
acentuada) corta o nome ali, e sobra só o fim dele. O módulo procurava
a leitura pelo caminho do fim cortado e, por último, por arquivo lido
cujo nome fosse exatamente esse fim -- o arquivo real, com o começo do
nome, nunca batia. Relatado pela IA de uma sessão real de um projeto
que usa o módulo; reproduzido num projeto de teste. Corrigido em
`leitura_valida_do_nome_citado` (`lib/common.sh`): vale também o
arquivo lido cujo nome inteiro termina com o trecho citado e aparece
escrito no texto. Testado com 7 começos de nome (com espaço, acento,
hífen, sublinhado), 3 nomes e 3 jeitos de citar: passa só quando o
arquivo citado foi lido; outro arquivo de nome parecido, lido no lugar
dele, continua barrando; onde o nome não é cortado, igual à versão
anterior.

### 2026-12-27-caminho-com-glob-expandia-contra-a-pasta-atual

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* um caminho com `*` ou `?` (padrão de busca) passado pela
função que resolve caminho virava, sem aviso, nomes de arquivo da
pasta onde o gancho rodava; o mesmo padrão dava resultados diferentes
conforme a pasta atual.

*Em detalhe técnico:* `resolve_path_string` (`ganchos/lib/common.sh`)
dividia o caminho com `for parte in $combinado`, sem aspas, sujeito à
expansão de nome de arquivo do shell. Achado pelos testes de
[decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>),
que passam padrões de listagem pela função: rodados de duas pastas
atuais diferentes, davam resultados diferentes. A divisão passou a ser
por `read -r -a`, sem expansão; pra caminho sem `*` nem `?`, a saída é
a mesma de antes (conferido contra a versão anterior da função, com
caminhos relativos, absolutos, `.`, `..`, barra dupla e letra de
unidade).

### 2026-12-28-emoji-na-mensagem-de-commit-passava-pelo-vigia-do-git

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* com o padrão "qualquer emoji" declarado pra mensagem de
commit, um commit com emoji no título ou no corpo passava pelo vigia do
git.

*Em detalhe técnico:* `scripts/hooks/commit-msg` lia a peça 5 com um
leitor próprio, que comparava `valor=` como expressão comum: `@emoji`
virava o texto literal "@emoji". Só `tipo=proibido` era lido; `motivo=` e
`ignorar-maiusculas=` não valiam. Relatado pela IA de uma sessão real de um projeto que usa o módulo; reproduzido num projeto de teste. Resolvido por [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

### 2026-12-28-segunda-linha-da-mensagem-ficava-fora-da-forma-do-corpo

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* texto corrido na segunda linha da mensagem de commit passava
pela forma do corpo declarada (lista de itens).

*Em detalhe técnico:* o corpo era `tail -n +3` do arquivo da mensagem,
que pula a linha 2, com `#` fixo como caractere de comentário. Relatado pela IA de uma sessão real de um projeto que usa o módulo; reproduzido num projeto de teste.
Resolvido por [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

### 2026-12-28-terminal-escrevia-fora-da-pasta-de-tarefa

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* com a pasta de tarefa exigida, um comando de terminal
escrevia arquivo do projeto fora dela sem nenhuma trava -- restaurar um
arquivo pelo git, redirecionamento, `cp`, `sed -i`.

*Em detalhe técnico:* a trava de `worktree: obrigatoria`
(`antes-da-acao.sh`, seção 2) só rodava na ação de escrever ou editar.
Relatado pela IA de uma sessão real de um projeto que usa o módulo; reproduzido num projeto de teste. Resolvido por [decisions/0079](<../decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>).

### 2026-12-28-commit-feito-fora-da-ia-nunca-era-julgado

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* as perguntas de julgamento do commit (mensagem em outro
idioma, narrativa da investigação) só valiam pro commit feito pela IA;
commit feito no terminal passava sem julgamento.

*Em detalhe técnico:* o juiz do momento commit só existia como
verificador ligado na própria ferramenta de IA; o comentário de
`scripts/hooks/commit-msg` dizia isso. Relatado pela IA de uma sessão real de um projeto que usa o módulo; reproduzido num projeto de teste. Resolvido por [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).

### 2026-12-28-trava-da-pasta-de-tarefa-olhava-a-pasta-da-sessao

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* dentro de uma pasta de tarefa, a trava deixava escrever em
qualquer lugar, até fora dela: na pasta principal e em outra worktree.

*Em detalhe técnico:* `antes-da-acao.sh`, seção 2, comparava só a pasta
atual da sessão com o glob de `worktree: obrigatoria`; o caminho do
arquivo nunca era olhado. Achado lendo o código, pela IA de uma sessão
real de um projeto que usa o módulo; reproduzido num projeto de teste.
Resolvido por [decisions/0079](<../decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>).

### 2026-12-28-commit-direto-em-branch-protegida-passava-pelo-git

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* commit direto na branch estável ou na de integração, feito
pelo git sem a IA, passava: os vigias do git só barravam envio que
reescreve e rebase.

*Em detalhe técnico:* só `antes-da-acao.sh`, seção 3b, barrava commit
direto, pelo texto do comando da IA; `scripts/hooks/pre-commit` só
conferia versão. Achado lendo o código e o manual, pela IA de uma sessão
real de um projeto que usa o módulo; reproduzido num projeto de teste.
Resolvido por [decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>).

### 2026-12-28-projeto-novo-sem-commit-nao-comecava-dentro-das-regras

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* num projeto sem nenhum commit, o primeiro commit na branch
estável só passava com a frase da pessoa, e a pasta de tarefa só nascia
da branch de integração no remoto -- sem ela lá, ou sem remoto, o gancho
parava.

*Em detalhe técnico:* a seção 3b tratava o primeiro commit como commit
direto; `criar-pasta-de-tarefa.sh` fazia `git fetch origin <integração>`
e parava no erro. O nome `origin` estava fixo também em
`depois-de-entrar-na-pasta-de-tarefa.sh`, na seção 3b, em
`tarefa_inicio` e em `branch_integracao_da_tarefa`. Achado lendo o
código, pela IA de uma sessão real de um projeto que usa o módulo;
reproduzido num projeto de teste. Resolvido por [decisions/0078](<../decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>).

### 2026-12-28-juiz-do-commit-rodava-em-comando-que-nao-era-commit

**Confirmado por:** leitura de código.

*Em resumo:* o juiz ligado pra rodar só antes de commit rodou num comando
que não era commit (um laço listando pastas).

*Em detalhe técnico:* o filtro de comando da ferramenta deixa passar
comando que ela não consegue analisar
([pitfalls.md](<pitfalls.md#2026-08-28-filtro-if-falha-aberto-em-comando-nao-parseavel>));
o juiz então roda e aprova pelo passo "não sendo commit, aprove" de
`assistentes/juiz.md`. Observado uma vez por uma sessão real de um
projeto que usa o módulo; a causa é a documentada. Resolvido por [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).

### 2026-12-31-mensagem-que-nao-e-da-pessoa-contava-como-da-pessoa

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* uma mensagem que não foi a pessoa quem escreveu -- o aviso de uma tarefa
agendada, o relatório de um assistente rodando em segundo plano, a
mensagem de outra sessão -- passa pelo mesmo gancho da mensagem da
pessoa, e conta como dela.

*Em detalhe técnico:* a ferramenta de IA usada no projeto de origem chama o momento "a
pessoa mandou uma mensagem" também nesses casos, sem dado que diga a
origem ([pitfalls.md](<pitfalls.md#2026-12-31-momento-mensagem-da-pessoa-dispara-sem-a-pessoa>)).
`mensagem-da-pessoa.sh` apaga a marca de bloqueio sem resposta, as
perguntas pendentes e a liberação de commit direto, e grava a frase
`AUTORIZO-TRAVA` ou outra frase de liberação que vier no texto. Teste
num projeto descartável: um aviso de assistente terminado apagou a
marca, e a ação seguinte passou; um relatório com
`AUTORIZO-TRAVA: <motivo>` no texto liberou a trava pendente. Limite
registrado em `concept.md`, Limites reconhecidos; o que o projeto faz pra
isso não acontecer, em
[COMO-USAR.md, Pra valer sem brecha](<../COMO-USAR.md#pra-valer-sem-brecha-o-que-o-projeto-faz>);
o que falta no módulo, em [tasks.md](<tasks.md#em-aberto>).

### 2026-12-31-abertura-de-pr-pelo-sinonimo-gh-pr-new-passava

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* `gh pr new`, sinônimo de `gh pr create` no próprio gh, abria PR sem a
revisão, o gabarito e a base conferidos.

*Em detalhe técnico:* as seções 3b e 3c de `antes-da-acao.sh` reconheciam só `gh pr create`;
`gh pr create --help` lista `gh pr new` como sinônimo. Resolvido por [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) e
[decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

### 2026-12-31-conferencias-do-git-puladas-por-abreviacao-config-env-ou-apelido

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* a IA conseguia pular os vigias do git com `--no-verify` abreviado, com
`--config-env` ou com um apelido do git.

*Em detalhe técnico:* `git_conferencia_desligada` comparava `--no-verify` inteiro e pulava
`--config-env` sem olhar a chave; o subcomando era a primeira palavra,
sem trocar apelido. No git 2.47.3, `git commit --no-verif`,
`git --config-env=core.hooksPath=V commit` (e com espaço) e
`git -c alias.ci='commit --no-verify' ci` gravaram o commit sem rodar o
vigia; `--no-ver` o git recusa por ser ambíguo. `-c include.path=<arquivo>`
traz qualquer configuração de outro arquivo, inclusive `core.hooksPath`.
Resolvido por [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) e [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

### 2026-12-31-reescrita-de-branch-protegida-passava-por-reset-ou-pelo-nome

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* reescrever ou apagar uma branch protegida passava sem a frase de
segurança quando o comando era um `reset` sem `--hard` ou quando ele
nomeava a branch estando noutra.

*Em detalhe técnico:* `comando_reescreve_historico` só contava `reset --hard`, e a seção 3b
só olhava a branch atual: `git reset --soft HEAD~1`, `reset` sem modo,
`--mixed` e `--keep` na branch protegida, e `git branch -f`,
`update-ref refs/heads/<protegida>`, `checkout -B` e `push origin
+<protegida>` rodados de outra branch passavam. Resolvido por [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) e
[decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

### 2026-12-31-merge-com-mensagem-lia-a-mensagem-como-branch

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* `git merge --no-ff -m "<mensagem>" <branch>` na branch de integração era
barrado como mesclagem sem PR, procurando PR de uma branch chamada como
a mensagem.

*Em detalhe técnico:* a seção 3b tomava a primeira palavra sem `-` depois de `merge` como a
branch -- `"Mescla` no exemplo --, e o bloqueio é dos que só a pessoa
resolve. Resolvido por [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) e [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

### 2026-12-31-pasta-atual-numa-subpasta-desligava-as-regras-de-documento

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* com a conversa numa subpasta do projeto, as regras de ordem entre
documentos, de último do escopo, de sincronia e de portão deixavam de
valer.

*Em detalhe técnico:* `antes-da-acao.sh` (seção 2) e `depois-da-acao.sh` tiravam a pasta
atual do começo do caminho do arquivo pra casar com os modelos da
declaração; numa subpasta, o caminho ficava absoluto e não casava com
nenhum. Teste: editar um documento que depende de outro, sem ler o
outro, barrou com a pasta atual na raiz e passou com ela numa subpasta.
Resolvido por [decisions/0082](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>).

### 2026-12-31-ferramenta-interna-valia-por-pedaco-de-texto

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* caminho ou comando que só mencionava uma pasta da ferramenta interna do
projeto escapava da leitura obrigatória e da pasta de tarefa.

*Em detalhe técnico:* `is_internal_tooling_path` aceitava o nome da pasta em qualquer ponto do
caminho (`src/<interna>/x`, `<interna>/../src/x`), e
`command_touches_internal_tooling` aceitava o nome em qualquer ponto do
comando, inclusive num comentário. Resolvido por [decisions/0082](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>).

### 2026-12-31-caminho-protegido-escapava-no-segundo-redirecionamento-e-partido-por-aspas

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* um caminho protegido escapava da trava do terminal quando era o segundo
destino de um redirecionamento, ou quando vinha partido por aspas dentro
de código.

*Em detalhe técnico:* a seção 0p conferia só o primeiro destino de redirecionamento de cada
pedaço, e `texto_cita_protegido` procurava o nome literal, que
`"nome.j''son"` ou `"nome.j""son"` não contém; e nome montado por um
programa ou relativo a uma pasta trocada por `cd` no mesmo comando não
aparece no texto. Resolvido por [decisions/0082](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>) e [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

### 2026-12-31-nome-com-espaco-ou-acento-escapava-da-conferencia-do-commit

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* arquivo com espaço ou acento no nome entrava no commit sem as
conferências de conteúdo.

*Em detalhe técnico:* a seção 3 percorria a lista do `git diff --cached --name-only` partida
em espaços, e o git põe entre aspas o nome com acento
([pitfalls.md](<pitfalls.md#2026-12-31-git-poe-aspas-em-nome-com-acento>));
`git show ":<pedaço>"` não achava nada, e o padrão não via o conteúdo.
Resolvido por [decisions/0082](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>).

### 2026-12-31-conteudo-do-commit-so-conferido-no-comando-que-a-ia-escreve

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* as regras de conteúdo do commit (emoji, esquema puro, padrão em arquivo)
só valem quando a IA escreve `git commit` de um jeito reconhecido, e só
para o que já estava preparado antes do comando.

*Em detalhe técnico:* a seção 3 confere o índice no momento em que o comando chega, pelo
texto `git commit`: `git -C <pasta> commit`, `git add x && git commit`,
`git commit -a` e `git commit <arquivo>` passam sem a conferência do
conteúdo que vai mesmo pro commit; e os vigias do git só conferem a
mensagem ([decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>)),
então commit feito fora da IA não passa por elas. Resolvido por [decisions/0089](<../decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>).

### 2026-12-31-ultimo-do-escopo-contava-a-si-mesmo-no-commit

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* editar duas vezes o documento que fecha um escopo travava o commit,
embora a edição tivesse passado.

*Em detalhe técnico:* `artefato_ultimo_violacoes_em_log` marcava qualquer entrada do mesmo
escopo depois do último, inclusive a do próprio último. Resolvido por [decisions/0083](<../decisions/0083-ultimo-do-escopo-e-sincronia-pelo-arquivo-inteiro.md>).

### 2026-12-31-sincronia-comparava-so-o-trecho-editado

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* marcar como feito um item de uma lista que continuava com itens abertos
pedia pra tocar o arquivo de sincronia, como se o estado tivesse mudado.

*Em detalhe técnico:* na edição, a seção 2 passava à sincronia só o trecho antigo e o novo;
o estado mudava no trecho sem mudar no arquivo. Resolvido por [decisions/0083](<../decisions/0083-ultimo-do-escopo-e-sincronia-pelo-arquivo-inteiro.md>).

### 2026-12-31-resposta-do-juiz-com-texto-ou-cerca-barrava

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* com a resposta do juiz declarada em JSON, uma aprovação com uma frase
antes ou dentro de cerca de código barrava o commit; e o motivo de um
bloqueio aparecia como o JSON inteiro.

*Em detalhe técnico:* `julgamento_aprovado` comparava a resposta inteira com a forma; e
`julgamento_motivo` só tirava "bloqueado:" da forma de texto. Resolvido
por [decisions/0084](<../decisions/0084-resposta-do-juiz-lida-no-fim-sem-cerca.md>).

### 2026-12-31-remover-pasta-de-tarefa-nao-removia

**Confirmado por:** leitura de código.

*Em resumo:* o gancho de remover pasta de tarefa não removia a pasta.

*Em detalhe técnico:* `remover-pasta-de-tarefa.sh` só rodava o "antes de remover" declarado.
Na ferramenta usada no projeto de origem, com o gancho ligado, a
remoção fica toda com ele ([pitfalls.md](<pitfalls.md#2026-12-31-remocao-de-pasta-de-tarefa-por-gancho-fica-com-o-gancho>)):
a pasta, o registro dela no git e a branch ficavam. Resolvido por [decisions/0085](<../decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md>).

### 2026-12-31-revisao-de-pr-valia-de-qualquer-tarefa

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* uma revisão de PR feita pra uma tarefa liberava abrir o PR de outra.

*Em detalhe técnico:* a seção 3c olhava só a última linha de `pr-review-log.txt`, diário
único do projeto, sem saber de que tarefa ela era. Resolvido por [decisions/0086](<../decisions/0086-revisao-de-pr-vale-pra-branch-da-tarefa.md>).

### 2026-12-31-vigias-do-git-deixavam-passar-sem-a-biblioteca

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* sem a biblioteca do módulo, os vigias do git deixavam passar commit
direto em branch protegida e mensagem fora das regras.

*Em detalhe técnico:* `commit-msg` saía com sucesso, e `pre-commit`, `pre-push` e `pre-rebase`
pulavam a conferência de branch protegida. Teste com só a pasta
`scripts/hooks/` copiada: commit direto em `main` e título com emoji
passaram. Resolvido por [decisions/0087](<../decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md>).

### 2026-12-31-comentario-do-vigia-de-rebase-dizia-que-nao-ha-no-verify

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* o comentário do vigia de rebase dizia que `git rebase` não tem
`--no-verify`.

*Em detalhe técnico:* no git 2.47.3, `git rebase --no-verify` pula o `pre-rebase`; o lado da
IA já barrava essa forma ([decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>)).
Comentários de `pre-rebase` e `pre-push` corrigidos junto com [decisions/0087](<../decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md>).

### 2026-12-31-protecao-de-branch-no-github-com-nomes-fixos-e-valores-como-texto

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* o script de proteção de branch no GitHub tinha os nomes de duas branches
escritos no código e mandava dois valores como texto.

*Em detalhe técnico:* `configurar-protecao-branch.sh` percorria `develop main`, contra
[decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>), e usava `-f` (valor sempre texto) em
`required_status_checks=null` e na contagem de aprovações; o corpo
montado pelo próprio gh, apontado pra uma porta local fechada, tinha
`"required_status_checks": "null"` e `"required_approving_review_count":
"0"` ([pitfalls.md](<pitfalls.md#2026-12-31-gh-api-f-manda-sempre-texto>)).
Resolvido aplicando [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>): as branches vêm da declaração (peça 8), com
`-F`. Não rodado contra o GitHub.

### 2026-12-31-assistentes-sem-como-listar-arquivos-sem-a-acao-de-listar

**Confirmado por:** leitura de código e da documentação da ferramenta.

*Em resumo:* numa ferramenta sem ação própria de listar arquivos, os assistentes do
módulo ficavam sem como listar.

*Em detalhe técnico:* a lista `pode:` só tinha `listar`; a ferramenta usada no projeto de
origem lista pelo terminal em alguns sistemas
([pitfalls.md](<pitfalls.md#2026-12-31-ferramenta-sem-acao-propria-de-listar-arquivos>)),
e todo comando fora da lista é barrado. Resolvido por [decisions/0088](<../decisions/0088-assistentes-listam-arquivos-pelo-git.md>).

### 2027-01-01-comando-com-texto-em-varias-linhas-barrado

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma (peça 17), um comando com texto em várias
linhas -- `git commit -m` com título e tópicos -- era barrado, como se cada
linha do texto fosse um comando.

*Em detalhe técnico:* `fx_elementos` escrevia um elemento por linha e as
palavras do comando com a quebra de linha dentro; cada linha do texto
chegava à classificação como um elemento sem caixa, fora do fluxo. Barra
invertida no fim da linha virava uma palavra, uma linha de comentário
(`# ...`) era lida como comando, e os comandos rodados chegavam a `rodou`
achatados numa linha. Teste num projeto descartável:
`git commit -m "Titulo<quebra><quebra>- topico um<quebra>- topico dois"`,
com `commit` declarado, barrado com os tópicos citados como comandos.
Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-falha-depois-de-a-caixa-passar-nao-contava

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, o comando de conferência de uma caixa (os
testes, por exemplo) rodava de novo depois de ela passar, falhava, e a
caixa continuava cumprida.

*Em detalhe técnico:* a caixa só era conferida enquanto atual, e `rodou`
valia com qualquer sucesso desde que ela ficou atual, mesmo com uma falha
depois. Teste num projeto descartável: `rodou` com sucesso, a caixa passa;
o mesmo comando falha; a caixa e as seguintes ficam como estavam.
Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-o-que-chega-do-remoto-contava-como-trabalho

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, `git pull` trazia commits de outras pessoas, e
eles eram tratados como mudança fora do fluxo; os arquivos deles contavam
como mudados pelo trabalho; e um PR mesclado pela pessoa reabria a caixa
que abriu o PR.

*Em detalhe técnico:* a ação `commit` via todo commit desde o ponto de
partida, e `fx_mudados` comparava cada arquivo com o ponto de partida; a
ação `pr` via só os PRs abertos, então o PR mesclado sumia, e sumir conta
como mudança. Teste num projeto descartável com remoto: commit de outra
pessoa trazido por `git pull`, barrado como commit e arquivo fora do fluxo.
Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-caixas-do-fim-perdidas-fora-da-pasta-da-tarefa

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, removida a pasta da tarefa, as caixas do fim
(limpeza) não fechavam nem apareciam pra pessoa.

*Em detalhe técnico:* o andamento era o da branch da pasta de cada
chamada: na pasta principal, a sessão caía no andamento de outra branch,
que começava do zero, e o da tarefa nunca mais era conferido nem entrava
nas linhas da resposta. A conta das linhas já mostradas era por sessão, e o
histórico, por branch. Teste num projeto descartável: tarefa numa pasta
própria, `git worktree remove` dela a partir da pasta principal; a consulta
`estado` mostra a primeira caixa da branch principal, e a caixa de limpeza
da tarefa fica aberta. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-so-a-primeira-frase-da-mensagem-valia

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, com várias frases da pessoa na mesma mensagem,
só a primeira de cada tipo valia, sem aviso sobre as outras.

*Em detalhe técnico:* `fx_frase` devolvia o texto depois da primeira vez que
a frase aparecia. Teste num projeto descartável: duas
`AUTORIZO-PULAR-CAIXA:` em duas linhas, só a primeira caixa pulada, e o
aviso só dela. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-frase-valia-em-qualquer-lugar-da-mensagem

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, a frase da pessoa valia em qualquer lugar da
mensagem, até em "não AUTORIZO-PULAR-CAIXA: x".

*Em detalhe técnico:* `fx_frase` procurava a frase em qualquer ponto do
texto. Teste num projeto descartável: "não AUTORIZO-PULAR-CAIXA: c0" pulou
a caixa. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-erro-no-fim-da-resposta-antes-do-primeiro-registro

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, antes do primeiro registro, o fim da resposta
mostrava um erro: o arquivo `historico` não existe.

*Em detalhe técnico:* `fx_linhas_que_faltam` contava as linhas com
`wc -l < historico 2>/dev/null`; o redirecionamento da entrada falha antes
do da saída de erro, e a mensagem do shell sai. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-pr-para-qualquer-base

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, a ação `pr` aceitava PR pra qualquer base, e
`pr:<base>` era aceito na declaração com o alvo ignorado.

*Em detalhe técnico:* `fx_acao_pr` não lia o alvo nem a base do comando, e
a conferência da declaração só confere o nome da unidade. Teste num projeto
descartável: com `faz=pr:main`, `gh pr create --base outra` passou.
Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-alvo-de-unidade-que-nao-leva-alvo-ignorado

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, uma caixa podia declarar alvo pra uma unidade
que não leva alvo (`commit:x`, `limpo:x`, `pr-aberto:x`); a declaração era
aceita e o alvo, ignorado.

*Em detalhe técnico:* a conferência da declaração só conferia o nome da
unidade; a unidade sem alvo não lia o alvo, e nada dizia quais unidades não
levam alvo além do texto da descrição. Teste num projeto descartável:
`faz=commit:x` aceito, sem aviso. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-nome-de-arquivo-com-acento-citado-pelo-git

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, um arquivo com acento no nome não contava como
mudado, nem pelo caminho que a caixa declara.

*Em detalhe técnico:* `fx_mudados` e `fx_arquivos` liam a lista de
arquivos do git sem `-z`; com `core.quotepath` no padrão, o git cita o nome
com acento entre aspas e com escapes. Teste num projeto descartável:
`mudou:docs/ação.md` não passou com o arquivo mudado. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

### 2027-01-01-gh-sem-resposta-fazia-os-prs-sumirem

**Confirmado por:** leitura de código e teste ao vivo.

*Em resumo:* no fluxograma, quando o gh não respondia (rede), os PRs da
branch pareciam ter sumido, e a caixa que abriu o PR reabria.

*Em detalhe técnico:* o retrato da ação `pr` saía vazio quando o gh
falhava, e a comparação com a última conferência via cada PR como sumido.
Teste num projeto descartável, com um gh inventado que falha: a caixa do PR
reaberta. Resolvido por [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>).

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.14.0 | 08-09-2026 | Achado novo registrado: lista de leitura obrigatória escrita direto no código quebrava o agnosticismo do módulo, em dois pontos (lib/common.sh, session_start_import_check.sh); rastrear leitura só pelo nome do arquivo (sem a pasta) tinha risco real de colisão. | Correção de agnosticismo da lista de leitura obrigatória |
| 0.13.0 | 08-09-2026 | Achado novo registrado: isenção de leitura obrigatória não normalizava barra invertida do Windows, nunca batendo pra Read/Write/Edit; isenção também pulava, por engano, a checagem de frescor de leitura parcial. | Resolução de [decisions/0023](<../decisions/0023-frescor-por-tokens-estimados-substitui-janela-por-numero-de-acoes.md>) |
| 0.1.0 | 27-08-2026 | Criação inicial -- dois achados registrados. | Criação inicial do módulo |
| 0.2.0 | 27-08-2026 | Achado novo registrado (teste isolado da restrição de Read). | Segunda rodada de correção do sistema de conformidade |
| 0.3.0 | 28-08-2026 | Dois achados novos registrados (checagens de emoji/esquema/licença/antes-depois no momento da edição; auto-portão de pre_commit_hygiene.sh). | Correção da falha aberta do filtro `if` |
| 0.4.0 | 28-08-2026 | Achado novo registrado (teste isolado da ficha/síntese e de session_start_reset.sh), retroativo a trabalho já feito nesta sessão sem registro. | Fechamento da lacuna de documentação da ficha/síntese (decisions/0012) |
| 0.5.0 | 28-08-2026 | Achado novo registrado (padrão de emoji incluía bloco de setas tipográficas, bloqueando commit legítimo). | Correção do padrão de emoji em lib/common.sh |
| 0.6.0 | 28-08-2026 | Quatro achados novos registrados, todos testados isoladamente antes do commit: reset indevido da ficha na compactação, corrupção e perda de fato na ficha por escrita concorrente, AUTORIZO-TRAVA disparado por texto de exemplo citado, e a lacuna de trava mecânica em pitfalls/findings/decisions. | Correção do bloqueio real dos ganchos de conformidade |
| 0.7.0 | 28-08-2026 | Achado novo registrado (item 5 perdia a alternativa de `schemas/`, revelado numa segunda rodada de teste mais rigorosa, cobrindo limite exato da janela, isolamento entre módulos, itens 6/7/8 e falso positivo do placeholder). | Correção do bloqueio real dos ganchos de conformidade |
| 0.8.0 | 28-08-2026 | Cinco achados novos registrados: formato de resposta errado em todo gancho `agent`/`prompt`; modo automático da sessão nega ferramenta a gancho `agent`, mesmo com formato corrigido; dois defeitos reais na checagem nova de documentação-antes-do-teste; conflito de opção e problema de locale do `grep` na checagem nova de tom pessoal; frase de confirmação cadastrada mas nunca usada. | Resolução de [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>) |
| 0.9.0 | 29-08-2026 | Dois achados novos registrados: `SessionStart` ainda reseta a ficha no evento `resume` (correção de 28-08-2026 cobriu só `compact`); `AUTORIZO-TRAVA` disparado por reticências numa narrativa, variante não coberta pela correção de 28-08-2026 contra o placeholder `<motivo>`. | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.10.0 | 29-08-2026 | Achado novo registrado: frases de confirmação exigiam pontuação exata (vírgula), sem aviso de quase-acerto quando faltava. | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.11.0 | 29-08-2026 | Achado novo registrado: `scripts/hooks/pre-commit` nunca detectava subida de versão de verdade em documento só com a tabela "Controle de versão", sem tabela de cabeçalho. | Resolução de [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) |
| 0.12.0 | 04-09-2026 | Achado novo registrado: worktree nova nunca via `.claude/agents`, `.claude/hooks` nem `modulos/conformidade`, por ficarem fora do controle de versão. | Resolução de [decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>) |
| 0.19.0 | 19-12-2026 | Achado novo registrado: chave de frescor por `basename` vazava entre escopos diferentes com arquivo de mesmo nome -- corrigida junto com o motor de artefatos (peça 2). | Resolução de [decisions/0040](<../decisions/0040-motor-de-artefatos-com-template-de-caminho-e-dependencia.md>) |
| 0.20.0 | 19-12-2026 | Achado novo registrado: portão geral de `AUTORIZO-TRAVA`, na segurança de edição, pulava checagens marcadas "sem exceção" (emoji, padrão absoluto, ponteiro-só-aponta em modo bloqueio) -- revelado pelo primeiro teste integrado de ponta a ponta contra os dois despachantes. | Resolução de [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>) |
| 0.21.0 | 19-12-2026 | Achado novo registrado: os quatro ganchos `agent` citavam caminho fixo de instalação do próprio módulo (`modulos/conformidade/`), incompatível com decisions/0036. | Resolução de [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>) |
| 0.22.0 | 19-12-2026 | Achado novo registrado: hardcode de `develop`/`main`/`CLAUDE.md` ia muito além do lembrete de `SessionStart` -- mais oito arquivos afetados. | Resolução de [decisions/0053](<../decisions/0053-branch-protegida-por-papel-substitui-nome-fixo.md>) |
| 0.23.0 | 21-12-2026 | Quatro achados novos: duas versões paralelas do módulo; verificadores `agent` barrados pelas travas do próprio módulo; frescor por tamanho do arquivo da conversa expirando cedo demais; comando antes de remover worktree que nunca rodava no projeto de origem. | Resolução de [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>) e [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) |
| 0.24.0 | 21-12-2026 | Seis achados novos: trava de git e de PR lendo o comando inteiro como um texto só; entrega com repositório limpo disparando por palavra comum; trava de versão exigindo versão nova dentro da mesma tarefa; revisores usando a branch padrão do remoto como base; cópias do módulo dentro do projeto de origem e revisores ausentes nele; vigias do git sem efeito nas pastas de trabalho de tarefa. | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) |
| 0.25.0 | 21-12-2026 | Achado novo: modelo de PR com caminho fixo no código, procurado na pasta de trabalho da tarefa, com reserva no próprio módulo; nenhum modelo de mensagem de commit do projeto chegava à IA. | Resolução de [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>) |
| 0.26.0 | 21-12-2026 | Achado novo: juiz sem a consulta do módulo numa sessão em modo automático, por autorização na forma `bash <script> *`. | Resolução de [decisions/0071](<../decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md>) |
| 0.27.0 | 27-12-2026 | Doze achados novos: juiz barrado ao abrir as próprias instruções por comando de terminal; juiz recebendo a regra do projeto antes da própria lista; juiz sem nome e sem aprovação no modo automático; juiz tomando a própria instrução como vinda dos dados; caminho com `*` ou `?` expandindo contra a pasta atual; `AUTORIZO-TRAVA` liberando tudo até a mensagem seguinte; `fluxo=sim` só saindo pela liberação geral; "conte e pare" sem trava depois; proibir pelo nome do comando deixando outro comando; citação de nome com espaço nunca se resolvendo; IA podendo pular ou desligar as conferências do git; IA podendo mexer nas próprias regras. | Resolução de [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>), [decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>), [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) e [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>) |
| 0.28.0 | 28-12-2026 | Oito achados novos: emoji na mensagem de commit passando pelo vigia do git; segunda linha da mensagem fora da forma do corpo; terminal escrevendo fora da pasta de tarefa; commit feito fora da IA nunca julgado; trava da pasta de tarefa olhando a pasta da sessão; commit direto em branch protegida passando pelo git; projeto novo sem commit sem começo dentro das regras; juiz do commit rodando em comando que não era commit. | Resolução de [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>) a [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.29.0 | 31-12-2026 | Dezenove achados novos: mensagem que não é da pessoa contando como dela; `gh pr new` passando; conferências do git puladas por abreviação, `--config-env` ou apelido; reescrita de branch protegida por `reset` ou pelo nome; merge com mensagem lido como branch; pasta atual numa subpasta desligando as regras de documento; ferramenta interna valendo por pedaço de texto; caminho protegido escapando no segundo redirecionamento e partido por aspas; nome com espaço ou acento escapando do commit; conteúdo do commit só conferido no comando que a IA escreve; último do escopo contando a si mesmo; sincronia pelo trecho; resposta do juiz com texto ou cerca; remoção de pasta de tarefa que não removia; revisão de PR de qualquer tarefa; vigias do git sem a biblioteca; comentário do vigia de rebase; proteção de branch no GitHub com nomes fixos; assistentes sem como listar. | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
| 0.30.0 | 01-01-2027 | Onze achados novos, do fluxograma: comando com texto em várias linhas barrado; falha depois de a caixa passar sem contar; o que chega do remoto contando como trabalho; caixas do fim perdidas fora da pasta da tarefa; só a primeira frase da mensagem valendo; frase valendo em qualquer lugar; erro no fim da resposta antes do primeiro registro; PR pra qualquer base; alvo de unidade que não leva alvo ignorado; nome de arquivo com acento citado pelo git; gh sem resposta fazendo os PRs sumirem. | Resolução de [decisions/0092](<../decisions/0092-fluxograma-segue-a-tarefa-e-julga-so-o-trabalho-dela.md>) |
