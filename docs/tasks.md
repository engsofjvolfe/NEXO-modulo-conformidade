# Tasks — Conformidade

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Tasks |
| Versão | 0.39.0 |
| Data | 31-12-2026 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

> Lista mutável de pendências só deste módulo. Lida depois de
> `concept.md`/`architecture.md`, antes de mexer em qualquer coisa.
> Atualizada direto conforme resolve. Assim que uma pendência vira
> decisão de verdade, o item aqui vira só um ponteiro pra ADR em
> `decisions/` — nunca um resumo paralelo do que a decisão já diz.
> Pendência resolvida (com ou sem ADR) não é apagada — vira item
> riscado na seção `Resolvidas`. Pendência específica do projeto
> hospedeiro (não do código deste módulo em si) não entra aqui --
> este arquivo viaja pro repositório separado do módulo, que precisa
> servir qualquer projeto hospedeiro. Cada item usa data explícita
> (não "hoje", "esta sessão" ou "nesta rodada") -- entrada datada
> nunca é reescrita depois, então uma referência relativa ao tempo
> perde o sentido assim que alguém lê o item bem depois de escrito.
>
> Cada item segue [a regra de escrita geral](../CONVENCOES.md#como-escrever):
> resumo simples primeiro, detalhe técnico depois.

## Índice
- [Em aberto](#em-aberto)
- [Resolvidas](#resolvidas)
- [Controle de versão](#controle-de-versão)

## Em aberto

- [ ] **Ler a origem de cada mensagem, quando a ferramenta a entregar.**

      *Resumo simples:* em 31-12-2026, o módulo não tem como saber se a mensagem que chega no momento "a pessoa mandou uma mensagem" é mesmo da pessoa.

      *Detalhe técnico:* ver [findings.md](<findings.md#2026-12-31-mensagem-que-nao-e-da-pessoa-contava-como-da-pessoa>) e `concept.md`, Limites reconhecidos. Até a ferramenta entregar a origem, o que torna isso determinístico é do projeto ([COMO-USAR.md, Pra valer sem brecha](<../COMO-USAR.md#pra-valer-sem-brecha-o-que-o-projeto-faz>)). Com a origem na entrada: um dado declarável no bloco `chamada` (peça 12), e mensagem que não é da pessoa não libera nada nem encerra a espera.

- [ ] **Avaliar dois bloqueios vistos de passagem em 31-12-2026.**

      *Resumo simples:* achados fora do que foi corrigido, sem teste próprio.

      *Detalhe técnico:* `git merge --abort` (ou `--continue`) na branch de integração é barrado por "merge sem --no-ff"; a base do PR na branch estável só é vista na forma `--base <nome>` (não `-B` nem `--base=`).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0081.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* `git commit --no-verif`, `gh pr new` e `git reset --soft HEAD~1` na branch protegida barrados; `git ci` com apelido da pessoa passa. Ver [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0082.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* com a conversa numa subpasta, editar documento que depende de outro sem ler o outro barra; commit com arquivo de nome acentuado conferido. Ver [decisions/0082](<../decisions/0082-caminho-vale-pelo-lugar-que-indica.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0083.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* editar duas vezes o último do escopo e commitar passa; marcar um item feito numa lista com outros abertos não pede sincronia. Ver [decisions/0083](<../decisions/0083-ultimo-do-escopo-e-sincronia-pelo-arquivo-inteiro.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0084.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* com o juiz de verdade e a forma JSON declarada, resposta com texto antes aprova e o motivo do bloqueio aparece sozinho. Ver [decisions/0084](<../decisions/0084-resposta-do-juiz-lida-no-fim-sem-cerca.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0085.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* pasta de tarefa criada e removida pela ferramenta some; com arquivo fora de commit, fica e a ferramenta mostra o motivo. Ver [decisions/0085](<../decisions/0085-remover-pasta-de-tarefa-remove-a-worktree.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0086.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* revisão rodada na pasta da tarefa libera o PR dela e não o de outra. Ver [decisions/0086](<../decisions/0086-revisao-de-pr-vale-pra-branch-da-tarefa.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0087.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* sem a biblioteca, o commit é barrado com a pasta procurada. Ver [decisions/0087](<../decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0088.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* revisor listando por `git ls-files` numa ferramenta sem ação de listar. Ver [decisions/0088](<../decisions/0088-assistentes-listam-arquivos-pelo-git.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0089.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* commit feito no terminal, fora da IA, com texto proibido num arquivo é recusado pelo vigia, citando o padrão e o arquivo. Ver [decisions/0089](<../decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>).

- [ ] **Confirmar ao vivo, numa sessão real, decisions/0090.**

      *Resumo simples:* em 31-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* um comando que muda um caminho protegido, leva uma branch protegida pra trás, faz commit pulando os vigias ou mescla sem PR, de um jeito que o texto não mostra, para o trabalho até a pessoa responder; PR aberto fora do gabarito é visto no fim da resposta; o tempo a mais por ação num projeto real. Ver [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>).

- [ ] **Confirmar ao vivo, numa sessão real, o vigia da mensagem de commit pela biblioteca (decisions/0076).**

      *Resumo simples:* em 28-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* num projeto hospedeiro, depois de a pasta do módulo que ele chama ter o código novo: commit feito no terminal com emoji no título ou no corpo é barrado citando o padrão; texto corrido na linha 2 é barrado; commit com editor e `-v` passa sem contar o modelo comentado. Ver [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

- [ ] **Confirmar ao vivo o commit direto barrado pelo vigia do git e a liberação presa ao commit da IA (decisions/0077).**

      *Resumo simples:* em 28-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* commit pelo terminal na branch estável e na de integração barrado; `merge --no-ff` passa; com `AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA` escrita pela pessoa, o commit direto que a IA faz passa uma vez, com a linha `vigia do git:pre-commit` em `overrides.log`, e um commit feito fora da IA continua barrado. Ver [decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>).

- [ ] **Confirmar ao vivo o começo de um projeto novo (decisions/0078).**

      *Resumo simples:* em 28-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* primeiro commit na branch estável sem frase, pela IA e pelo git; pedir pasta de tarefa antes dele recusa com o caminho; pasta sem remoto, com remoto sem a branch de integração e com remoto de outro nome. Ver [decisions/0078](<../decisions/0078-projeto-novo-comeca-dentro-das-regras-sem-remoto-fixo.md>).

- [ ] **Confirmar ao vivo a pasta de tarefa pelo lugar do arquivo e pelo efeito (decisions/0079).**

      *Resumo simples:* em 28-12-2026, testado só num projeto de teste.

      *Detalhe técnico:* dentro de uma pasta de tarefa, escrever na pasta principal ou noutra worktree barra e em `/tmp` passa; redirecionamento pra fora barra antes; `git restore`, `cp` ou `sed -i` noutra pasta de trabalho param o trabalho até a pessoa responder; o tempo a mais por comando num projeto real. Ver [decisions/0079](<../decisions/0079-pasta-de-tarefa-pelo-lugar-do-arquivo-e-pelo-efeito.md>).

- [ ] **Confirmar ao vivo o julgamento do commit pelo vigia do git (decisions/0080).**

      *Resumo simples:* em 28-12-2026, testado só com um comando-juiz inventado.

      *Detalhe técnico:* com `juiz:` declarado e a ferramenta real do projeto: commit no terminal com mensagem em outro idioma é barrado com o motivo do juiz; a ferramenta aberta pelo comando trata o juiz como assistente do módulo; o tempo que o commit passa a esperar. Ver [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>).

- [ ] **Avaliar vigia pras operações que gravam commit sem passar por `pre-commit` nem `commit-msg`.**

      *Resumo simples:* cherry-pick e revert sem conflito, `am`, `merge --ff-only` e `pull --ff-only` gravam commit direto em branch protegida sem vigia e sem padrões nem julgamento da mensagem.

      *Detalhe técnico:* ver [pitfalls.md](<pitfalls.md#2026-12-28-operacoes-do-git-que-gravam-commit-sem-pre-commit>), [decisions/0077](<../decisions/0077-commit-direto-barrado-tambem-pelo-vigia-do-git.md>) e [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>). Nenhum vigia novo em 28-12-2026.

- [ ] **Avaliar `core.commentChar=auto` e a isenção de mesclagem por título no vigia da mensagem.**

      *Resumo simples:* com `auto`, o vigia só enxerga `#` e pode barrar por engano; a forma do corpo isenta mesclagem só pelos títulos "Merge branch" e "Merge pull request".

      *Detalhe técnico:* `MERGE_HEAD` (`mesclagem_em_andamento`), já usado pelo julgamento, seria o sinal do git pra isenção. Ver [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

- [ ] **Avaliar o custo do vigia da mensagem.**

      *Resumo simples:* cerca de 263 ms por commit, contra 117 ms antes, medido com a máquina ocupada.

      *Detalhe técnico:* cada função da biblioteca relê o bloco de padrões. Ver [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>).

- [ ] **Confirmar ao vivo, numa sessão real, as regras protegidas e as
      conferências do git (decisions/0075).**

      *Resumo simples:* em 28-12-2026, testado só chamando os ganchos
      num projeto de teste e com a configuração real de um projeto
      hospedeiro, numa sessão de teste.

      *Detalhe técnico:* confirmar, num projeto hospedeiro: editar o
      arquivo de regras, o que liga a ferramenta de IA ou a pasta do
      módulo para o trabalho até a mensagem da pessoa; `git commit
      --no-verify` também; ler esses arquivos pela ação de leitura
      continua valendo; os comandos do dia a dia da lista do terminal
      passam, inclusive em laços. Ver
      [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>).

- [ ] **Confirmar ao vivo, numa sessão real, o bloqueio sem resposta e
      a lista de comandos permitidos no terminal (decisions/0074).**

      *Resumo simples:* em 28-12-2026, os dois foram testados só
      chamando os ganchos num projeto de teste.

      *Detalhe técnico:* confirmar, num projeto hospedeiro: depois de
      trava que só a pessoa resolve, nenhuma ação passa até a mensagem
      seguinte, e o juiz continua conferindo o fim da resposta; trava
      que a IA resolve não para o trabalho; com a peça 15 declarada,
      comando fora da lista é barrado e os da lista passam, inclusive
      encadeados e com here-document. Ver
      [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>).

- [ ] **Confirmar ao vivo, numa sessão real, `AUTORIZO-TRAVA` liberando
      só a trava que barrou, naquela ação, uma vez, e o lembrete de
      `fluxo=sim` (decisions/0073).**

      *Resumo simples:* em 27-12-2026, a liberação nova e o lembrete
      foram testados só chamando os ganchos num projeto de teste.

      *Detalhe técnico:* confirmar, num projeto hospedeiro: o aviso da
      mensagem diz qual trava e qual ação foram liberadas; a ação
      liberada passa uma vez e a seguinte, igual, volta a ser barrada;
      outra trava na mesma resposta continua barrando; ler um artefato
      `fluxo=sim` passa e traz a pergunta depois. Ver
      [decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>).

- [ ] **Confirmar ao vivo, numa sessão real, cada assistente do módulo
      fazendo só o que a lista `pode:` dele declara (decisions/0072).**

      *Resumo simples:* em 27-12-2026, a lista e a trava foram testadas
      só chamando o gancho num projeto de teste; nenhum assistente de
      uma sessão real, ligado pela consulta e reconhecido pelo nome,
      foi visto ainda.

      *Detalhe técnico:* confirmar, num projeto hospedeiro com
      `assistente-nome` declarado na peça 12 e cada assistente ligado
      por `<modulo>/scripts/consulta.sh instrucoes <nome>`: o juiz
      confere a edição, o commit e o fim da resposta sem bloqueio nem
      aviso de comando negado; a revisão de PR chama os quatro
      revisores e cada um termina a revisão; ação fora da lista, se
      vier, é barrada com a lista no motivo e o assistente refaz pelo
      que ela permite. Ver
      [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>).

- [ ] **Confirmar ao vivo, numa sessão real em modo automático, o juiz
      chamando os scripts do módulo pelo caminho (decisions/0071).**

      *Resumo simples:* em 21-12-2026, numa sessão real, só a consulta
      do fim da resposta foi vista funcionando, autorizada por inteiro
      e ainda com `bash` na frente; a chamada pelo caminho, nos três
      momentos, ainda não foi vista.

      *Detalhe técnico:* confirmar, num projeto hospedeiro com os dois
      scripts autorizados pelo caminho (`<modulo>/scripts/consulta.sh *`,
      `<modulo>/scripts/cadeia.sh *`): o juiz roda a consulta sem aviso
      de comando negado na edição (inclusive `julgamentos edicao
      <arquivo>` e `cadeia.sh <arquivo>`), no commit e no fim da
      resposta. Ver
      [decisions/0071](<../decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md>).

- [ ] **Confirmar ao vivo, numa sessão real, a peça 14 (gabaritos de
      commit e de PR, decisions/0070).**

      *Resumo simples:* testada em 21-12-2026 num projeto de teste
      descartável, com declaração e entrada fabricadas (13 casos,
      inclusive de dentro de uma pasta de trabalho de tarefa), nunca
      dentro do fluxo real de uma sessão.

      *Detalhe técnico:* confirmar, num projeto hospedeiro real com o
      bloco `gabaritos` declarado: (1) `git commit` e `gh pr create`
      barram antes da leitura do gabarito e passam depois; (2) corpo de
      PR sem uma seção declarada em `secao=` barra; (3) a leitura do
      gabarito da pasta principal vale de dentro de uma pasta de
      trabalho de tarefa. Ver
      [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>).

- [ ] **Confirmar ao vivo, numa sessão nova, decisions/0062 a 0069.**

      *Resumo simples:* trava de git olhando só o pedaço git do
      comando, etiqueta e pasta limpa conferidas ao abrir PR, versão
      subindo uma vez por tarefa, revisores enxergando o trabalho ainda
      não salvo, e o projeto chamando o módulo sem nada copiado e sem
      o módulo conhecer ferramenta de IA nenhuma -- testados isolados
      em 21-12-2026 (funções chamadas direto, ganchos com entrada
      fabricada num formato de ferramenta inventado, repositórios de
      teste), nunca dentro do fluxo real de uma sessão.

      *Detalhe técnico:* confirmar, num projeto hospedeiro real: (1)
      comando só de leitura terminado em `test -f` passa numa branch
      protegida, e `git push --force` barra; (2) `gh pr create` com
      arquivo fora do commit na pasta da tarefa barra, e com a pasta
      limpa passa; a resposta em que o PR abre, sem a etiqueta
      declarada, barra no fim, e com ela passa; (3) commit de ajuste
      num documento que a tarefa já versionou passa sem versão nova;
      (4) a revisão de PR (`assistentes/revisar-pr.md`) usa a branch
      de integração declarada, lista arquivo ainda fora do commit e
      registra que rodou (`scripts/consulta.sh registrar-revisao`);
      (5) os assistentes, registrados pelo projeto na ferramenta de IA
      dele apontando pra `assistentes/` do módulo, aparecem e rodam;
      (6) verificadores de julgamento do projeto conseguem rodar `git`
      de leitura; (7) o verificador traz o dado `assistente` nas
      próprias chamadas, lê arquivo sem ser barrado pela leitura
      obrigatória, e a leitura dele não libera a sessão principal; (8)
      o julgador de edição roda `scripts/cadeia.sh`, lê as partes
      pertinentes da cadeia e barra texto que contraria um documento de
      que o arquivo depende; depois de a conversa ser resumida, editar
      exige ler de novo; (9) de dentro de uma pasta de trabalho de
      tarefa, `git push --force` e `git rebase` de branch protegida
      barram de verdade; (10) cada gancho, chamado pelo arquivo do
      projeto com `CONFORMIDADE_PROJETO`, lê a entrada pelo bloco
      `chamada` (peça 12), e cada aviso sai no formato declarado pra
      aquele momento; (11) o juiz (`assistentes/juiz.md`), ligado
      pelo projeto em edição, commit e resposta, barra quando uma
      pergunta declarada (peça 13) tem resposta sim, e aprova quando
      não; ação proibida pelo nome (`superficie=acao`) barra, e a que
      pede confirmação pergunta. Ver
      [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>)
      a
      [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>).

- [ ] **Confirmar ao vivo, numa sessão nova, as peças 10 e 11 e o
      vocabulário novo de declaração (decisions/0061).**

      *Resumo simples:* testado isolado, contra um projeto de mentira
      com a mesma estrutura e a mesma lista de declaração do projeto
      de origem (48 casos passando), nunca dentro do fluxo real de uma
      sessão.

      *Detalhe técnico:* ver
      [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>),
      Consequências.

- [ ] **Instalar e testar este módulo num SEGUNDO projeto hospedeiro,
      com convenção diferente da do projeto de origem (outro nome de
      branch de integração, outra estrutura de pastas, ou sem nenhuma
      declaração).** Confirma de verdade que nenhuma regra de projeto
      ficou no código -- até agora testado só contra a estrutura do
      projeto de origem. Ver
      [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>).

- [ ] **Testar ao vivo `gh pr create --body-file` com corpo fora do
      modelo, confirmando que a seção 3c de `antes-da-acao.sh`
      bloqueia de verdade.** Ver
      [decisions/0059](<../decisions/0059-checagem-do-corpo-do-pr-tambem-via-body-file.md>).

- [ ] **Confirmar ao vivo, numa sessão nova, `depende-de-escrita=`
      (peça 2, decisions/0055).**

      *Resumo simples:* testado isolado -- direto na função
      `artefato_pai_nao_escrito`, com estado de edição fabricado na
      ficha da sessão, nunca dentro do fluxo real de uma ferramenta.

      *Detalhe técnico:* confirmar, numa sessão nova, com
      `depende-de-escrita=` declarado: (1) editar o filho sem o pai ter
      sido escrito (só lido, ou nem isso) bloqueia, citando o id certo;
      (2) escrever o pai primeiro libera a edição do filho; (3)
      `AUTORIZO-TRAVA: <motivo>` libera sem escrever, quando não havia
      nada a registrar naquela etapa.

- [ ] **Confirmar ao vivo, numa sessão nova, as sete peças genéricas de
      convenção de projeto acrescentadas em 19-12-2026.**

      *Resumo simples:* `lib/convencao.sh` (novo) e os arquivos que
      passam a consumi-lo (`antes-da-acao.sh`,
      `depois-da-acao.sh`, `mensagem-da-pessoa.sh`, mais
      `scripts/hooks/commit-msg`, com parser POSIX próprio -- os dois
      despachantes substituem os sete hooks originais desta rodada,
      ver [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>))
      foram conferidos só por sintaxe (`bash -n`) e por teste isolado
      (funções chamadas direto, fora do fluxo real de um gancho, contra
      um arquivo de instruções sintético) -- nenhum deles foi visto
      bloqueando/liberando de verdade, dentro do fluxo real de uma
      ferramenta, numa sessão nova que já carregue os arquivos
      corrigidos desde o início (mesma limitação de sempre, ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

      *Detalhe técnico:* ver
      [decisions/0039](<../decisions/0039-marcador-dedicado-descobre-arquivo-de-instrucoes-do-hospedeiro.md>)
      a
      [decisions/0049](<../decisions/0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>).
      Confirmar, num projeto hospedeiro de teste com arquivo de declaração
      e os quatro blocos (`artefatos`, `padroes`, `sincronia-estado`,
      `portoes-julgamento`) declarados de verdade: (1) peça 1 --
      `antes-da-acao.sh` (seção 1) e `antes-da-acao.sh`
      (seção 3, item 9) resolvem o arquivo de instruções pelo marcador,
      sem adivinhação;
      (2) peça 2 -- edição de um artefato com `depende-de=` sem leitura
      fresca do pai bloqueia, com leitura fresca libera; artefato
      catálogo (`/**`) e artefato tipo `comando=` casam certo; (3) peça
      3 -- `so-ponteiro=sim` nos dois modos (bloqueio, julgamento); (4)
      peça 4 -- `ultimo-do-escopo=sim` bloqueia edição fora de ordem, nos
      dois momentos (edição, commit); (5) peça 5 -- `padrao:` bloqueia
      nas quatro superfícies (`edicao`, `commit-mensagem`,
      `commit-diff`, `esquema-embutido`); (6) peça 6 -- `sincronia:`
      bloqueia transição de estado sem o destino tocado, com e sem
      `sinal=`; (7) peça 7 -- `portao:` pergunta/confirma nos dois tipos
      de gatilho (caminho, contagem), `salvo-se-tocado=`/`gatilho-exceto=`
      suprimem certo; `portoes_frases_declaradas()` alimenta
      `mensagem-da-pessoa.sh` de verdade. Risco documentado em cada ADR,
      não uma garantia nova: template malformado (`{escopo}` ausente ou
      duplicado) não é validado -- tende a não casar nada, sem aviso.

- [ ] **Confirmar ao vivo, numa sessão nova, os dois despachantes
      (`antes-da-acao.sh`, `depois-da-acao.sh`)
      acrescentados em 19-12-2026.**

      *Resumo simples:* mesma pendência acima, agora também cobrindo o
      fato de que `.claude/settings.json` passou a apontar só pros dois
      despachantes (matcher `"*"`, um por evento) em vez de doze
      scripts por responsabilidade -- conferido só por sintaxe
      (`bash -n`) e por teste de integração fora do fluxo real de um
      gancho (JSON fabricado, chamada direta via `bash`), nunca dentro
      do fluxo real de uma ferramenta. Risco próprio desta mudança,
      além do de peça 1-7: cada seção dentro de um despachante roda
      numa subshell `( ... )`, com o código de saída conferido logo
      depois (`EC=$?; [[ $EC -ne 0 ]] && exit $EC`) -- confirmar ao
      vivo que uma seção que bloqueia (`block()`, saída 2) realmente
      impede as seções seguintes de rodar, e que o Claude Code recebe
      o código de saída 2 (não 0) quando isso acontece.

      *Detalhe técnico:* ver
      [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>).

- [ ] **Confirmar ao vivo, numa sessão nova, os assistentes de
      `assistentes/` generalizados em 19-12-2026 (decisions/0051).
      Os itens (1) e (2) do detalhe abaixo deixaram de valer -- os
      mecanismos citados saíram na junção das duas versões
      ([decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>)).**

      *Resumo simples:* os quatro ganchos `agent` nativos citados na
      versão original desta pendência não existem mais -- removidos ou
      convertidos em decisions/0056/0057, depois de um bloqueio real,
      sem saída, confirmado ao vivo pelo condutor (ver
      [pitfalls.md](<pitfalls.md#2026-12-19-gancho-agent-trava-sozinho-quando-transcript-fica-grande-demais>)).
      A descoberta de convenção (`artefatos_linhas`, `sincronias_linhas`,
      resolução de branch de integração) foi testada isolada -- direto,
      fora do fluxo real de um gancho ou de uma chamada de assistente,
      contra uma cópia de teste de um projeto hospedeiro real. Nenhum
      dos seis assistentes, nem os dois ganchos `command` novos
      (`stop_auditor_final_check.sh`,
      checagem de conteúdo repetido dentro de `antes-da-acao.sh`),
      foi visto rodando de verdade dentro do fluxo real (mesma
      limitação de sempre, ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

      *Detalhe técnico:* confirmar, numa sessão nova, dentro de um
      projeto hospedeiro real com artefatos/sincronias declarados: (1)
      editar um artefato declarado SEM registro fresco de checagem de
      conteúdo repetido bloqueia, citando o escopo certo, e chamar
      `revisor-referencias-cruzadas` (alcance "módulo atual") de
      verdade (ferramenta Agent) grava a prova,
      liberando a próxima tentativa; (2) terminar a resposta, com
      edição real na sessão e sem registro fresco de `auditor-final`,
      bloqueia, e chamar o subagente libera; (3) os quatro revisores de
      PR e a revisão de PR (`assistentes/revisar-pr.md`) resolvem a branch de integração via
      `git symbolic-ref`, sem assumir `develop`/`main`; (4)
      `fiscal-das-instrucoes` monta o retrato de progresso citando os ids
      descobertos, não nome fixo. Ver
      [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>)
      e
      [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>).

- [ ] **Confirmar ao vivo, numa sessão nova, as duas peças novas
      (branch protegida por papel; pendência resolvida vira ponteiro,
      decisions/0052 e 0053) e a generalização de nome fixo nos oito
      arquivos adicionais que elas tocaram (`depois-da-acao.sh`,
      `mensagem-da-pessoa.sh`, `linha-de-status.sh`, `fim-da-resposta-fatos.sh`,
      `criar-pasta-de-tarefa.sh`, `depois-de-entrar-na-pasta-de-tarefa.sh`,
      `scripts/hooks/pre-push`, `scripts/hooks/pre-rebase`).**

      *Resumo simples:* testado isolado, fora do fluxo real de um
      gancho -- funções chamadas direto contra um repositório Git
      sintético, e uma chamada real a `antes-da-acao.sh` (JSON
      fabricado, via `bash`) bloqueando um `git rebase` numa branch
      protegida com nome agnóstico. Nenhum dos nove arquivos visto
      rodando dentro do fluxo real de uma ferramenta do Claude Code,
      nem os dois hooks nativos do git vistos rodando por um `git push`/
      `git rebase` de verdade (mesma limitação de sempre, ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

      *Detalhe técnico:* ver
      [decisions/0052](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>)
      e
      [decisions/0053](<../decisions/0053-branch-protegida-por-papel-substitui-nome-fixo.md>).
      Confirmar, num projeto hospedeiro real com as duas peças
      declaradas: (1) reescrever/commitar direto numa branch protegida
      bloqueia de verdade, com a frase `AUTORIZO-SOBRESCREVER-BRANCH-
      PROTEGIDA` liberando; (2) merge sem `--no-ff`/sem PR na branch de
      integração bloqueia; (3) PR direto pra branch estável bloqueia;
      (4) item de pendência marcado resolvido com resumo longo, sem
      link, bloqueia o commit; (5) o lembrete de pós-compactação
      (`conversa-resumida.sh`) aparece com o nome real do
      arquivo de instruções e das branches protegidas do projeto, nunca
      `CLAUDE.md`/`develop`/`main`.

- [ ] **Confirmar ao vivo, numa sessão nova, os mecanismos
      acrescentados em 18-12-2026.** Ver
      [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>)
      e
      [decisions/0038](<../decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>).

- [ ] **Confirmar de ponta a ponta, numa sessão nova, que os cinco
      mecanismos corrigidos em 27-08-2026 (segunda rodada daquele dia)
      bloqueiam de verdade.**

      *Resumo simples:* uma queixa direta -- "o sistema ainda deixa
      escolher se segue a trava ou não" -- revelou que boa parte do
      sistema nunca bloqueava de verdade: o formato de resposta que os
      ganchos revisados por IA usavam não é reconhecido pelo Claude
      Code como decisão de bloqueio, então eles só "avisavam". Cinco
      pontos corrigidos; a mesma sessão que corrige não consegue
      confirmar o bloqueio ao vivo (ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

      *Detalhe técnico:* cinco pontos a confirmar: (1) o gancho `agent`
      de revisão de commit (`if: Bash(git commit *)`) bloqueia um
      commit de verdade quando encontra fato faltando, usando o formato
      `hookSpecificOutput.permissionDecision` (achado raiz, ver
      MANUAL.md 9.12); (2) o mesmo formato bloqueia o gancho de revisão
      de preview; (3) `pre_mandatory_reading_guard.sh` bloqueia `Read`
      de um arquivo fora da lista de seis, enquanto sobrar algum deles
      por ler (decisions/0006); (4) `fim-da-resposta-fatos.sh` bloqueia a
      resposta de terminar (`exit 2`) quando encontra um dos três fatos
      mecânicos, e libera com `AUTORIZO-TRAVA` (decisions/0007); (5) os
      três ganchos de julgamento do evento `Stop` -- este quinto ponto
      é o de confiança mais baixa dos cinco: mesmo se `decision:
      "continue"` não bloquear (documentação marca como experimental,
      sem exemplo confirmado -- ver decisions/0008), os outros quatro
      continuam valendo.

      *Nota de acompanhamento, 28-08-2026:* pontos (1) e (2) não se
      aplicam mais -- os dois ganchos `agent` citados (revisão de
      commit, revisão de preview) foram removidos por completo, e o
      formato de resposta que os motivava foi corrigido em todo o
      resto do sistema. Ver
      [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>).
      Pontos (3), (4) e (5) continuam válidos e ainda sem confirmação.

- [ ] **Confirmar de ponta a ponta, numa sessão nova, que os quatro
      mecanismos criados em 27-08-2026 (criação do módulo) bloqueiam
      de verdade.**

      *Resumo simples:* tudo foi testado isolado (funções chamadas
      direto, fora do fluxo real de um gancho) — ver
      [findings.md](findings.md) — porque a mesma sessão que escreveu
      o código não consegue ver a correção valendo de verdade (ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).
      Falta confirmar ao vivo, numa sessão que já carregue os arquivos
      corrigidos desde o início.

      *Detalhe técnico:* quatro pontos a confirmar: (1)
      `pre_mandatory_reading_guard.sh` bloqueia de verdade uma
      ferramenta como `Bash` antes da leitura obrigatória, e libera
      `Read`/`TodoWrite` (decisions/0001); (2) `fim-da-resposta-fatos.sh` não
      lista mais a pasta principal como "worktree esquecida" por
      engano (decisions/0002); (3) um commit tocando um `.md` com
      esquema embutido contendo `description`/`example` é bloqueado de
      verdade (decisions/0003); (4) o gancho de `Stop` pergunta sobre
      instrução do usuário esquecida quando existir uma de verdade
      (decisions/0004).

- [ ] **Confirmar de ponta a ponta, numa sessão nova, os mecanismos
      corrigidos em 28-08-2026 (bloqueio real dos ganchos de
      conformidade).**

      *Resumo simples:* a sessão que corrige não consegue ver a
      correção valendo de verdade, porque os ganchos rodam a partir da
      pasta principal do repositório, não da worktree onde a correção
      foi escrita. Cinco pontos corrigidos naquele dia, ainda sem
      confirmação numa sessão limpa, que já carregue os arquivos
      corrigidos desde o início.

      *Detalhe técnico:* cinco pontos a confirmar: (1) `SessionStart`
      não apaga mais a ficha na compactação (só em
      início/retomada/limpeza de verdade); (2) a ficha se recupera
      sozinha de um estado corrompido (arquivo vazio ou JSON inválido),
      sem precisar de intervenção manual; (3) `AUTORIZO-TRAVA` não
      dispara mais por um texto de exemplo citado, só por um motivo de
      fato escrito; (4) a leitura manual obrigatória dos seis
      documentos expira depois de 20 ações, exigindo releitura; (5) os
      itens 13 (achado sem registro) e 14/15 (escolha sem ADR) de
      `pre_edit_safety.sh` sinalizam nos casos certos e destravam pelas
      frases de confirmação específicas. Ver
      [findings.md](<findings.md#2026-08-28-sessionstart-sem-matcher-reseta-a-ficha-na-compactacao>)
      em diante, e
      [decisions/0013](<../decisions/0013-frescor-uniforme-de-leitura-substitui-permanencia.md>).

- [ ] **Confirmar de ponta a ponta, numa sessão nova, os mecanismos
      corrigidos em 29-08-2026.** Ver
      [decisions/0015](<../decisions/0015-sessionstart-nao-reseta-mais-a-ficha-no-evento-resume-e-janela-de-frescor-maior.md>),
      [decisions/0016](<../decisions/0016-autorizo-trava-rejeita-reticencias-sem-motivo-real.md>),
      [decisions/0017](<../decisions/0017-comandos-git-gh-isentos-da-leitura-manual-obrigatoria.md>)
      e
      [decisions/0018](<../decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md>).

- [ ] **Confirmar ao vivo, numa sessão nova, os quatro revisores de PR,
      o comando que os chama juntos, e o gancho novo em `gh pr create`
      -- incluindo, agora, se isso vale de dentro de uma worktree, não
      só na pasta principal.**

      *Resumo simples:* os quatro assistentes de revisão de PR, o
      comando que os dispara juntos, e o gancho que confere se a
      revisão já rodou antes de abrir o PR foram escritos e conferidos
      por sintaxe, em 29-08-2026, mas nenhum foi chamado de verdade
      ainda -- mesma limitação já registrada em
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>):
      a sessão que escreve uma mudança em `.claude/` não vê essa
      mudança valendo de verdade nela mesma.

      *Detalhe técnico:* ver
      [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>).
      Confirmar, numa sessão nova: (1) cada um dos quatro assistentes
      roda quando chamado pelo nome; (2) o comando dispara os quatro em
      paralelo e junta o resultado; (3) `pre_pr_review_check.sh`
      bloqueia `gh pr create` quando não há revisão registrada, ou
      quando a última revisão é anterior à última edição, e libera
      quando a revisão está em dia.

      *Nota de acompanhamento, 03-09-2026:* todo o conteúdo de
      `assistentes/`, `.claude/hooks/`, `.claude/settings.json` e o
      resto do material retirado do remoto (ver `HANDOFF.md`, raiz)
      tinha sido apagado do disco por engano, não só retirado do
      controle de versão -- restaurado a partir do commit anterior à
      remoção (`git checkout <commit-pai> -- <caminhos>`, seguido de
      `git reset HEAD` pra tirar da área de stage, mantendo tudo fora
      do controle de versão como o `.gitignore` já previa). Na mesma
      data, tentativa de chamar os quatro revisores pelo nome
      (`subagent_type: revisor-testes`, etc.), de dentro de uma
      worktree de tarefa, falhou -- devolveu "Agent type 'revisor-testes'
      not found", listando só os tipos genéricos do Claude Code. Não é
      confirmação de que o problema é a worktree em si: essa mesma
      sessão tinha começado antes da restauração, e a configuração de
      agente/gancho só carrega uma vez, no início da sessão (mesmo
      limite já registrado em
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>))
      -- então o resultado pode ter sido só isso, não a worktree.
      Ponto novo que esta pendência precisa cobrir, além dos três já
      listados: (4) confirmar isso especificamente de dentro de uma
      worktree nova (`.claude/worktrees/<tarefa>/`), numa sessão que já
      comece depois da restauração -- não só na pasta principal, já que
      toda tarefa deste projeto roda numa worktree, nunca na pasta
      principal (CLAUDE.md, "Trabalho em múltiplas frentes"). Se não
      carregar de dentro da worktree, a causa mais provável é
      `${CLAUDE_PROJECT_DIR}`/a resolução de `.claude/settings.json` não
      alcançar a pasta principal a partir de um caminho de worktree --
      ainda sem confirmação nenhuma, nem a favor nem contra.

      *Nota de acompanhamento, 04-09-2026:* ponto (4) confirmado, numa
      worktree nova de tarefa do módulo `motor`, sessão começada depois
      da restauração: `${CLAUDE_PROJECT_DIR}` já resolve certo pra
      pasta principal (os ganchos do evento `Stop` disparavam
      normalmente dali, usando ferramenta de verdade) -- a causa real
      era mais estreita, e ficou totalmente diagnosticada e corrigida.
      Ver [decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>)
      e o achado correspondente em
      [findings.md](<findings.md#2026-09-04-worktree-nova-nunca-via-agentes-hooks-nem-modulo-conformidade>).
      A parte que ainda falta desta pendência -- confirmar se os quatro
      agentes de revisão passam a aparecer na lista de agentes
      disponíveis de uma sessão nova, iniciada depois desta correção --
      continua em aberto: a correção de 04-09-2026 não pôde ser testada
      nesse ponto específico dentro da própria sessão que a escreveu
      (mesmo limite já documentado em
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

- [ ] **Confirmar de ponta a ponta, numa sessão nova, que
      `pre_pr_description_check.sh` bloqueia de verdade um PR fora do
      modelo oficial.**

      *Resumo simples:* a trava foi escrita e ligada ao evento certo
      em 04-09-2026, mas ainda não foi vista bloqueando um PR de
      verdade, numa sessão que já carregue o arquivo desde o início.

      *Detalhe técnico:* mesma limitação já registrada nas pendências
      de confirmação acima -- a sessão que escreve o gancho não
      consegue ver a configuração de ganchos recarregar sozinha (ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

- [ ] **Confirmar ao vivo, numa sessão nova, os pontos corrigidos em
      08-09-2026 que ainda não foram vistos bloqueando de verdade.**

      *Resumo simples:* parte do que foi corrigido naquele dia já foi
      confirmado ao vivo dentro da própria sessão (negação de
      `cat`/`head`/`grep`; fluxo completo de leitura cheia seguida de
      edição; acesso ao material do módulo pela raiz através do atalho
      de pasta) -- essa parte virou nota de acompanhamento direto nas
      ADRs correspondentes, nunca item aqui, porque não faz sentido
      nascer pendência de algo que já foi visto funcionando. Os pontos
      abaixo são só o que ainda não foi visto, de verdade, bloqueando.

      *Detalhe técnico:* (1) leitura parcial (offset/limit) sem
      leitura cheia fresca antes bloqueando -- decisions/0023; (2)
      `Write` sobre arquivo já existente sem leitura fresca bloqueando
      -- mesma ADR; (3) `tail`, `sed` e `awk` negados (só
      `cat`/`head`/`grep` foram confirmados) -- decisions/0024; (4)
      editar diretamente a pasta de estado/autorização negado
      (`Edit(/.claude/hooks/state/**)`); (5) resposta com emoji de
      propósito bloqueando por `stop_emoji_check.sh` -- decisions/0026;
      (6) resposta com termo já explicado, mesmo resumido, não
      bloqueando mais por falso positivo.

- [ ] **Confirmar ao vivo, numa sessão nova, que o gancho de leitura
      obrigatória (`pre_mandatory_reading_guard.sh`) bloqueia e libera
      de verdade com a lista lida do `CLAUDE.md` (decisions/0028).**
      Ver [findings.md](<findings.md#2026-09-08-lista-de-leitura-obrigatoria-escrita-direto-no-codigo>)
      pro que já foi confirmado (a função que lê a lista, isolada, em
      08-09-2026); o gancho inteiro, dentro do fluxo real de uma
      ferramenta, ainda não foi visto bloqueando nem liberando.

- [ ] **Confirmar ao vivo, numa sessão nova, o caminho de worktree a
      ligar reaproveitando a lista de ferramenta interna
      (decisions/0029), e a checagem de autorização por Read nos três
      ganchos de IA (decisions/0030).**

      *Resumo simples:* as duas correções foram escritas e conferidas
      por sintaxe em 08-09-2026, mas não vistas ao vivo, numa sessão
      nova.

      *Detalhe técnico:* confirmar: (1) `ensure_worktree_links` liga as
      pastas certas numa worktree nova, lendo `internal_tooling_paths`
      em vez de lista fixa; (2) os três pontos que usam uma segunda
      inteligência artificial (revisão de edição, duas checagens do fim
      da resposta) conseguem checar `AUTORIZO-TRAVA` de verdade,
      usando a ferramenta Read em vez do comando negado `cat`.

- [ ] **Confirmar ao vivo, numa sessão nova, que um bloqueio do evento
      `Stop` cuja resposta só a pessoa resolve pergunta uma vez só,
      sem repetir sem fim (decisions/0033).**

      *Resumo simples:* a correção foi escrita e conferida por sintaxe
      em 09-09-2026, mas o próprio defeito só aparece de verdade numa
      sessão nova, que já carregue os arquivos corrigidos desde o
      início -- a sessão que escreveu a correção não consegue testar
      isso nela mesma.

      *Detalhe técnico:* confirmar, numa sessão nova: (1) um bloqueio
      de `fim-da-resposta-fatos.sh` (ex.: `git status` sujo) aparece uma vez,
      depois libera a resposta terminar, sem aparecer de novo sem
      mensagem nova; (2) o mesmo comportamento nos três pontos que
      usam uma segunda inteligência artificial no evento `Stop`; (3)
      uma mensagem nova de verdade reabre a possibilidade de perguntar
      de novo, se a situação ainda pedir.

- [ ] **Confirmar ao vivo, numa sessão nova, os mecanismos restaurados
      na recuperação de perda de dado de 10 a 16-09-2026.**

      *Resumo simples:* três dias de trabalho (08 a 10-09-2026) foram
      apagados por uma sessão anterior sem nunca ter sido commitados.
      Recuperados por comparação exaustiva entre as cópias automáticas
      que o Claude Code guarda de cada escrita/edição (nunca usando o
      estado do disco pra decidir o que tinha sido perdido, só pra
      aplicar a correção já decidida) -- método validado neste
      documento e nos arquivos tocados. Sem exceção: nenhuma parte do
      conteúdo restaurado foi vista funcionando de verdade nesta
      sessão, mesma limitação de sempre (a sessão que corrige não
      consegue ver a correção valendo de verdade nela mesma -- ver
      [pitfalls.md](<pitfalls.md#2026-08-27-configuracao-de-ganchos-nao-recarrega-na-mesma-sessao>)).

      *Detalhe técnico:* pontos restaurados nesta rodada, cada um
      precisando de confirmação ao vivo: (1) `pre_mandatory_reading_guard.sh`
      -- referência à lista antiga `MANUAL_MANDATORY_DOCS` (já removida
      por decisions/0028) trocada de volta pela leitura dinâmica de
      `mandatory_reading_doc_paths`; sem essa correção, o gancho
      bloquearia todo `Read` pra sempre; (2) `.claude/settings.json` --
      seis entradas de `permissions.deny` (`cat`/`head`/`tail`/`grep`/
      `sed`/`awk`, decisions/0024) e a separação entre `stop_emoji_check.sh`
      (mecânico) e o gancho de termo técnico (com IA), que tinham
      voltado a ficar misturados num só gancho `prompt` (decisions/0026);
      cópia sincronizada na raiz do projeto hospedeiro segue desatualizada
      até a próxima sessão nova de verdade (não numa compactação) rodar
      `session_start_sync_modulo.sh`; (3) `pre_git_rules.sh` -- auto-portão
      contra falha aberta do filtro `if` (decisions/0011); (4) `common.sh`
      -- comentários órfãos de várias funções, sem mudança de
      comportamento; (5) `docs/pitfalls.md`, `docs/handoff.md`,
      `decisions/0028` -- conteúdo de texto restaurado, sem efeito em
      código. Pontos que este método não conseguiu confirmar nem negar,
      por nunca terem passado por `Write`/`Edit` nesta sessão rastreada
      (sem cópia automática pra comparar): `pre_search_guard.sh`,
      `post_edit_track.sh`, `post_preview_track.sh`,
      `post_merge_reminder.sh`, `remover-pasta-de-tarefa.sh`,
      `linha-de-status.sh`, `scripts/instalar-hooks.sh`.

- [ ] **Confirmar ao vivo, numa sessão nova, a isenção de leitura
      obrigatória pro `CLAUDE.md`/transcrição (decisions/0035).**

      *Resumo simples:* escrita e testada por sintaxe em 10-09-2026,
      ainda não vista acontecendo de verdade.

      *Detalhe técnico:* confirmar, numa sessão nova, que um vigia do
      evento `Stop` consegue ler o `CLAUDE.md` e a transcrição sem cair
      na cascata de leitura obrigatória. A sincronização de cópias e o
      instalador que copiava, também listados aqui em 10-09-2026, saíram
      -- ver Resolvidas.

## Resolvidas

- [x] **Definir o critério objetivo de quando uma leitura deixa de
      valer.** Ver
      [decisions/0068](<../decisions/0068-leitura-vale-ate-o-resumo-e-a-cadeia-e-julgada-a-cada-edicao.md>).
- [x] **Liberar os ganchos tipo `agent` das travas do próprio módulo.**
      Ver
      [decisions/0067](<../decisions/0067-assistente-so-lendo-passa-pelas-travas-de-leitura.md>).
- [x] **Confirmar ao vivo a sincronização automática das cópias entre
      o módulo e o projeto hospedeiro (decisions/0034) e o instalador que
      copiava (decisions/0036).** Resolvido de outra forma -- nada é
      copiado: ver
      [decisions/0066](<../decisions/0066-projeto-chama-o-modulo-nada-copiado.md>).
- [x] **Conferir dois alarmes falsos vistos ao vivo.** Ver
      [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>)
      e
      [decisions/0063](<../decisions/0063-entrega-no-pr-com-etiqueta-e-pasta-limpa.md>).
- [x] **Juntar as duas versões paralelas do módulo numa só.** Ver
      [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>).
- [x] **Tirar do código do módulo toda regra de projeto que ainda
      estava fixa.** Ver
      [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>).
- [x] **Isolar o formato de entrada específico do Claude Code num
      lugar só.** Ver
      [decisions/0058](<../decisions/0058-isolamento-do-formato-de-entrada-da-ferramenta-hospedeira.md>).
- [x] **Checar o corpo do PR também quando o comando usa
      `--body-file`.** Ver
      [decisions/0059](<../decisions/0059-checagem-do-corpo-do-pr-tambem-via-body-file.md>).

- [x] **Confirmar ao vivo, com o modo automático da sessão desligado,
      que os ganchos decididos por IA conseguem usar ferramenta de
      verdade.** Resolvido de outra forma -- a pendência deixou de
      fazer sentido: nenhum gancho nativo `"type": "agent"` sobra no
      módulo (dois removidos por inutilidade, decisions/0056; dois
      convertidos pra exigir subagente real, decisions/0057) -- o
      limite de acesso a ferramenta sob modo automático era específico
      desse tipo de gancho, que não existe mais. Ver
      [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>).

- [x] **Avaliar se o lembrete do evento `SessionStart` (matcher
      `compact`) deveria parar de citar `CLAUDE.md`, `develop`/`main`
      e `handoff.md` por nome fixo.** Resolvido -- decisão explícita:
      nada cita nome nenhum, sem exceção. Virou gancho `command` que
      monta o lembrete em tempo real a partir do que o projeto declara
      (peças 1 e 8), em vez de `echo` de texto fixo. A mesma auditoria
      encontrou e corrigiu oito arquivos adicionais com o mesmo
      problema. Ver
      [decisions/0053](<../decisions/0053-branch-protegida-por-papel-substitui-nome-fixo.md>).

- [x] **Mecanizar a transição de pendência resolvida (`tasks.md`) pra
      ponteiro de ADR (`decisions/`).** Resolvido -- nona peça
      declarável (`pendencia-resolvida:`), confere no commit se todo
      item que virou resolvido é ponteiro curto, nunca resumo
      duplicado. Ver
      [decisions/0052](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>).

- [x] **Avaliar a lacuna entre conformidade real e conformidade-proxy
      nos mecanismos já existentes.** Resolvido no sentido de mitigado
      ao máximo mecanicamente possível, com o limite reconhecido por
      escrito (mesma categoria dos outros dois limites já aceitos
      nesses termos) -- confirmado que não dá pra fechar por completo
      sem inferir semântica de código, o que nenhum mecanismo deste
      módulo tenta fazer de propósito. Ver
      [decisions/0054](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>).

- [x] **Decidir se `.claude/agents/*.md` e o prompt do gancho `agent`
      continuam hardcoded ou entram na generalização das sete peças.**
      Resolvido -- decisão explícita: nada fica hardcoded. Os quatro
      ganchos `agent` e os cinco assistentes passam a descobrir a
      convenção declarada em tempo de execução. Ver
      [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>).

- [x] **Investigar a causa raiz do "modo sem perguntar" que bloqueou o
      gancho de `Stop` durante parte de uma sessão anterior.**
      Resolvido -- ver
      [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>).

- [x] **Confirmar ao vivo, numa sessão nova, o auto-portão contra
      falha aberta do filtro `if` nos dois ganchos `agent` (revisão de
      commit, revisão de preview).**
      Resolvido de outra forma -- os dois ganchos `agent` citados
      (revisão de commit, revisão de início do teste no preview) foram
      removidos por completo, substituídos por script comum
      (`pre_commit_hygiene.sh`, `pre_preview_check.sh`), cujo
      auto-portão já foi testado isoladamente de verdade, sem a
      limitação que motivou esta pendência. Ver
      [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>).

- [x] **Resolver de vez o gancho do evento `Stop` que exige resposta
      em formato de dado bruto (JSON), em vez de texto normal, e que
      ficava insistindo em achado já explicado na resposta.** Resolvido
      -- checagem de emoji virou fato mecânico (`stop_emoji_check.sh`,
      sem IA), gancho de julgamento restante ficou só com a pergunta
      sobre termo técnico, instrução menos propensa a falso positivo.
      Ver [decisions/0026](<../decisions/0026-checagem-de-emoji-no-fim-da-resposta-vira-fato-mecanico.md>).

- [x] **Corrigir `scripts/hooks/pre-commit` nunca detectando subida de
      versão em documento só com a tabela "Controle de versão", sem
      tabela de cabeçalho.** Resolvido -- ver
      [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>).

- [x] **Investigar a frase de confirmação "commit revisado, confirmado"
      não destravando `pre_commit_hygiene.sh`, relatado por outra
      sessão.** Resolvido -- ver
      [decisions/0018](<../decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md>).

- [x] **Confirmar ao vivo, numa sessão nova, a ficha/síntese
      ([decisions/0012](<../decisions/0012-ficha-sintese-substitui-releitura-do-diario-a-cada-checagem.md>)).**
      Resolvido, embora não do jeito planejado (nenhum teste isolado
      de propósito) -- a própria sessão que corrigiu o resto deste
      módulo ficou repetidamente bloqueada pela ficha travando de
      verdade (leitura manual obrigatória reaparecendo, mesmo depois
      de já satisfeita), confirmando ao vivo que o bloqueio funciona.
      Essa mesma experiência revelou dois defeitos novos na própria
      ficha, corrigidos na mesma rodada -- ver
      [findings.md](<findings.md#2026-08-28-sessionstart-sem-matcher-reseta-a-ficha-na-compactacao>)
      e
      [findings.md](<findings.md#2026-08-28-corrupcao-e-perda-de-fato-na-ficha-por-escrita-concorrente>).

- [x] **Completar a lista de ganchos em `architecture.md` com
      `pre_pr_review_check.sh` e `worktree_create_setup.sh`, cada um
      com sua própria ADR retroativa.**
      Resolvido -- ver
      [decisions/0031](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>)
      e
      [decisions/0032](<../decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md>).

- [x] **Auditar se `scripts/hooks/pre-commit` e `scripts/README.md`
      citam convenção específica do projeto onde este projeto foi
      usado pela primeira vez, fora do escopo genérico do resto deste
      código.**
      Resolvido -- a checagem em si já era genérica; comentários
      generalizados, sem citar caminho de projeto específico. Ver
      [decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>).

- [x] **Investigar `pre_git_rules.sh` bloqueando commit legítimo numa
      worktree de tarefa, achando que a branch ativa era `develop`.**
      Reproduzido ao vivo, de propósito, em 10-09-2026: `.cwd` (pasta
      atual que o Claude Code informa ao gancho) não acompanha um `cd`
      escrito dentro do próprio comando -- só a ferramenta
      `EnterWorktree` move a sessão de verdade. Sem correção de código
      -- comportamento correto do gancho, dado um jeito de trabalhar
      que este projeto já não recomenda. Ver
      [pitfalls.md](<pitfalls.md#2026-09-10-cwd-do-gancho-nao-acompanha-cd-dentro-do-proprio-comando>).

## Controle de versão

| Versão | Data | Alteração | Origem da alteração |
|---|---|---|---|
| 0.1.0 | 27-08-2026 | Criação inicial -- quatro pendências registradas. | Criação inicial do módulo |
| 0.2.0 | 27-08-2026 | Pendência nova acrescentada: confirmação de ponta a ponta dos cinco mecanismos corrigidos na segunda rodada (decisions/0006 a 0008). | Correção do formato de bloqueio que nunca era reconhecido pelo Claude Code |
| 0.3.0 | 28-08-2026 | Pendência de investigação da causa raiz do "modo sem perguntar" atualizada com pista nova; pendência nova acrescentada (confirmação do auto-portão de decisions/0011 nos dois ganchos agent). | Correção da falha aberta do filtro `if` |
| 0.4.0 | 28-08-2026 | Pendência nova acrescentada (confirmação da ficha/síntese, decisions/0012, numa sessão nova). | Fechamento da lacuna de documentação da ficha/síntese |
| 0.5.0 | 28-08-2026 | Pendência de confirmação da ficha/síntese resolvida (confirmada ao vivo por acidente, revelando dois defeitos novos, corrigidos na mesma rodada); pendência nova acrescentada (confirmação de ponta a ponta dos mecanismos desta rodada). | Correção do bloqueio real dos ganchos de conformidade |
| 0.6.0 | 28-08-2026 | Duas pendências resolvidas (causa raiz do "modo sem perguntar"; auto-portão dos dois ganchos `agent` removidos); pendência nova acrescentada (confirmar os quatro ganchos de IA restantes com o modo automático desligado); nota de acompanhamento na pendência de confirmação da segunda rodada, precisando quais dos cinco pontos ainda se aplicam. | Resolução de [decisions/0014](<../decisions/0014-remocao-dos-ganchos-tipo-agent-substituidos-por-script-mais-confirmacao.md>) |
| 0.7.0 | 29-08-2026 | Três pendências novas acrescentadas: dois relatos de outra sessão não reproduzidos nesta rodada (`pre_git_rules.sh`, frase de confirmação de commit); confirmação de ponta a ponta dos mecanismos corrigidos nesta rodada (decisions/0015 a 0017). | Correção de falsos bloqueios reportados de outra sessão + pedido de janela de frescor maior |
| 0.8.0 | 29-08-2026 | Pendência da frase de confirmação de commit resolvida -- ver decisions/0018. | Resolução de [decisions/0018](<../decisions/0018-frases-de-confirmacao-toleram-virgula-opcional.md>) |
| 0.9.0 | 29-08-2026 | Pendência nova resolvida na mesma rodada: `scripts/hooks/pre-commit` corrigido -- ver decisions/0019. | Resolução de [decisions/0019](<../decisions/0019-deteccao-de-versao-subida-em-documento-so-com-changelog.md>) |
| 0.10.0 | 29-08-2026 | Pendência nova acrescentada: confirmação ao vivo dos quatro revisores de PR, do comando que os chama juntos, e do gancho novo em `gh pr create`. | Resolução de [decisions/0020](<../decisions/0020-revisao-de-pr-por-assistentes-chamados-manualmente.md>) |
| 0.11.0 | 03-09-2026 | Nota de acompanhamento na pendência de confirmação dos quatro revisores de PR: todo o conteúdo deste módulo e do resto do material local tinha sido apagado do disco por engano (não só retirado do controle de versão), já restaurado; ponto novo (4) acrescentado, sobre confirmar isso especificamente de dentro de uma worktree, não só na pasta principal -- tentativa nesta mesma sessão, de dentro de uma worktree, não achou os quatro revisores pelo nome, mas não é confirmação limpa (sessão começou antes da restauração). | Achado durante a tarefa "aviso-radio-desligado-tela-jogo" do módulo motor |
| 0.12.0 | 04-09-2026 | Nota de acompanhamento na pendência de confirmação dos quatro revisores de PR: ponto (4) diagnosticado por completo e corrigido -- ver decisions/0021; parte restante (revisores aparecerem numa sessão nova, depois da correção) segue em aberto. | Achado durante a tarefa "confirmar-visual-barra-titulo" do módulo motor; resolução de [decisions/0021](<../decisions/0021-atalho-de-pasta-liga-material-local-em-toda-worktree.md>) |
| 0.13.0 | 04-09-2026 | Pendência nova acrescentada, sobre o formato de resposta exigido pelo gancho do evento `Stop`. | Achado ao vivo durante a tarefa "confirmar-visual-barra-titulo" do módulo motor |
| 0.14.0 | 04-09-2026 | Duas pendências novas acrescentadas. | Resolução de [decisions/0022](<../decisions/0022-checagem-do-corpo-do-pr-contra-o-modelo-oficial.md>) |
| 0.15.0 | 08-09-2026 | Pendência do formato de resposta em JSON do gancho `Stop` movida pra Resolvidas (decisions/0026); pendência nova sobre confirmação ao vivo dos pontos desta rodada, só com o que ainda não foi visto funcionando (o que já foi confirmado virou nota de acompanhamento direto nas ADRs, nunca item aqui); pendência nova sobre a regra absoluta no documento de instruções do projeto hospedeiro (decisions/0024), bloqueada até decisão sobre a leitura dos seis documentos obrigatórios do projeto hospedeiro. | Fechamento da rodada de frescor por tokens, negação de comando de Bash, atalho de pasta e checagem de emoji |
| 0.16.0 | 08-09-2026 | Pendência nova acrescentada: confirmação ao vivo do gancho de leitura obrigatória inteiro, com a lista lida do `CLAUDE.md` (decisions/0028). | Resolução de [decisions/0028](<../decisions/0028-lista-de-leitura-obrigatoria-lida-do-arquivo-de-instrucoes.md>) e [decisions/0027](<../decisions/0027-leitura-obrigatoria-ignora-ferramenta-sem-alvo-de-arquivo.md>) |
| 0.17.0 | 08-09-2026 | Três pendências já marcadas como feitas, mas ainda em "Em aberto" (causa raiz do "modo sem perguntar", auto-portão, ficha/síntese), movidas pra "Resolvidas" -- a de ficha/síntese era cópia duplicada de uma entrada que já existia lá; pendência nova acrescentada sobre confirmação ao vivo de decisions/0029 e 0030. | Resolução de [decisions/0029](<../decisions/0029-caminho-de-worktree-a-ligar-reaproveita-ferramenta-interna.md>) e [decisions/0030](<../decisions/0030-ganchos-de-ia-usam-read-em-vez-de-cat-pra-checar-autorizacao.md>) |
| 0.18.0 | 08-09-2026 | Três pendências específicas do projeto hospedeiro (não do módulo) removidas: auditoria linha a linha do `CLAUDE.md` do projeto hospedeiro; formalização retroativa apoiada num documento específico do projeto hospedeiro (`MANUAL.md`, seção 9); regra absoluta a acrescentar no arquivo de instruções do projeto hospedeiro. Nota da pendência de `architecture.md` ajustada, sem mais apontar pra pendência removida. | Correção de agnosticismo -- pendência específica de projeto não pertence ao repositório do módulo |
| 0.19.0 | 09-09-2026 | Toda referência a "hoje", "esta sessão" ou "nesta rodada" trocada por data explícita, em todo item -- entrada datada nunca é reescrita depois, então referência relativa ao tempo perde o sentido lida bem depois de escrita. Pendência do `architecture.md` (`pre_pr_review_check.sh`, `worktree_create_setup.sh`) resolvida, movida pra "Resolvidas". | Pedido explícito de reescrita atemporal; resolução de [decisions/0031](<../decisions/0031-revisao-de-pr-fica-desatualizada-e-fato-mecanico.md>) e [decisions/0032](<../decisions/0032-worktree-nova-liga-pastas-locais-por-atalho.md>) |
| 0.20.0 | 09-09-2026 | Pendência nova acrescentada: confirmação ao vivo, numa sessão nova, de que um bloqueio do evento `Stop` cuja resposta só a pessoa resolve pergunta uma vez só, sem repetir sem fim. | Resolução de [decisions/0033](<../decisions/0033-bloqueio-que-so-a-pessoa-resolve-pergunta-uma-vez-so.md>) |
| 0.21.0 | 10-09-2026 | Pendência nova acrescentada: confirmação ao vivo, numa sessão nova, da sincronização automática de `settings.json` e da isenção de leitura obrigatória pro `CLAUDE.md`/transcrição. | Resolução de [decisions/0034](<../decisions/0034-copia-de-settings-json-sincronizada-no-inicio-de-cada-sessao.md>) e [decisions/0035](<../decisions/0035-leitura-obrigatoria-libera-claude-md-e-transcricao-sempre.md>) |
| 0.22.0 | 10-09-2026 | Pendência de sincronização estendida (instalador de comando único, seis itens copiáveis, não só `settings.json`); pendência nova acrescentada: auditar se `scripts/hooks/pre-commit`/`scripts/README.md` citam convenção específica do projeto onde este módulo nasceu. | Instalação de um comando só (`scripts/instalar.sh`); remoção de `MANUAL.md` deste módulo, mantido só na raiz do projeto hospedeiro |
| 0.23.0 | 10-09-2026 | Pendência de confirmação ao vivo atualizada (localização de instalação livre, não mais caminho fixo); pendência de auditoria movida pra Resolvidas. | Resolução de [decisions/0036](<../decisions/0036-localizacao-de-instalacao-livre-marcador-substitui-caminho-fixo.md>) |
| 0.24.0 | 10-09-2026 | Pendência de `pre_git_rules.sh` (aberta desde 29-08-2026) movida pra Resolvidas, reproduzida ao vivo de propósito. | Fechamento de item pendente há mais tempo neste documento |
| 0.25.0 | 16-09-2026 | Pendência nova acrescentada. | Recuperação de conteúdo do módulo |
| 0.26.0 | 18-12-2026 | Pendência nova acrescentada: confirmação ao vivo dos mecanismos de 18-12-2026 (decisions/0037, decisions/0038). | Resolução de [decisions/0037](<../decisions/0037-excecao-para-sobrescrever-develop-ou-main.md>) e [decisions/0038](<../decisions/0038-copia-substitui-atalho-de-pasta-para-hooks-e-agents.md>) |
| 0.27.0 | 19-12-2026 | Duas pendências novas acrescentadas: confirmação ao vivo das sete peças genéricas de convenção de projeto (decisions/0039 a 0049); decisão futura sobre `.claude/agents/*.md`/prompt de gancho `agent` continuarem hardcoded, fora de escopo desta rodada. | Implementação das sete peças genéricas de convenção de projeto |
| 0.28.0 | 19-12-2026 | Pendência de confirmação ao vivo das sete peças atualizada (nomes de arquivo trocados pelos dois despachantes); pendência nova acrescentada: confirmação ao vivo dos dois despachantes (decisions/0050). | Resolução de [decisions/0050](<../decisions/0050-despachante-unico-por-evento-substitui-script-por-responsabilidade.md>) |
| 0.29.0 | 19-12-2026 | Duas pendências novas acrescentadas, fora de escopo de toda esta rodada: mecanizar a transição de pendência resolvida pra ponteiro de ADR; avaliar a lacuna entre conformidade real e conformidade-proxy nos mecanismos já existentes. | Frentes identificadas na auditoria que também deu origem ao contrato de convenção central (decisions/0039 a 0050), deferidas desde o início |
| 0.30.0 | 19-12-2026 | Pendência de decidir sobre `.claude/agents/*.md`/prompt de gancho `agent` resolvida, movida pra Resolvidas; pendência nova acrescentada: confirmação ao vivo dos quatro ganchos `agent` e cinco assistentes generalizados; pendência nova acrescentada, fora de escopo desta rodada: lembrete do `SessionStart` (`compact`) ainda cita nome fixo de projeto. | Resolução de [decisions/0051](<../decisions/0051-ganchos-de-julgamento-e-revisores-de-pr-descobrem-convencao-em-tempo-de-execucao.md>) |
| 0.31.0 | 19-12-2026 | Três pendências resolvidas, movidas pra Resolvidas (lembrete do `SessionStart`; mecanizar pendência-vira-ADR; lacuna real-vs-proxy); pendência nova acrescentada: confirmação ao vivo das duas peças novas (branch protegida, pendência resolvida) e dos oito arquivos adicionais corrigidos na mesma auditoria de agnosticismo. | Resolução de [decisions/0052](<../decisions/0052-pendencia-resolvida-vira-ponteiro-declaravel.md>) a [decisions/0054](<../decisions/0054-mitigacao-da-lacuna-entre-portao-de-codigo-e-escolha-real.md>) |
| 0.32.0 | 19-12-2026 | Pendência de confirmação do modo automático sem ganchos `agent` resolvida, movida pra Resolvidas (deixou de fazer sentido -- nenhum gancho nativo `agent` sobra); pendência dos quatro ganchos `agent`/cinco assistentes reescrita pra citar os dois ganchos `command` novos, que exigem subagente real; pendência nova acrescentada: confirmação ao vivo de `depende-de-escrita=`. | Resolução de [decisions/0055](<../decisions/0055-dependencia-de-escrita-distingue-de-dependencia-de-leitura.md>) a [decisions/0057](<../decisions/0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>) |
| 0.33.0 | 21-12-2026 | Quatro pendências resolvidas (junção das duas versões, nenhuma regra de projeto no código, isolamento do formato de entrada, corpo do PR em arquivo); seis pendências novas (liberar verificadores das travas do módulo, critério de frescor da leitura, dois alarmes falsos, confirmação ao vivo do vocabulário novo, segundo projeto hospedeiro, teste ao vivo do corpo do PR em arquivo); pendência dos assistentes ajustada (mecanismos de subagente saíram). | Resolução de [decisions/0060](<../decisions/0060-unificacao-das-duas-versoes-paralelas-do-modulo.md>) e [decisions/0061](<../decisions/0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>) |
| 0.34.0 | 21-12-2026 | Pendências resolvidas: dois alarmes falsos; liberar os ganchos tipo `agent` das travas do módulo; critério de quando uma leitura deixa de valer; sincronização das cópias e instalador que copiava (de outra forma). Pendência nova: confirmação ao vivo de decisions/0062 a 0069, inclusive a interface própria do módulo, sem ferramenta de IA (peça 12), e o juiz das perguntas declaradas (peça 13). | Resolução de [decisions/0062](<../decisions/0062-reescrita-de-historico-reconhecida-so-no-pedaco-git-do-comando.md>) a [decisions/0069](<../decisions/0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>) |
| 0.35.0 | 21-12-2026 | Pendência nova: confirmação ao vivo da peça 14 (gabaritos de commit e de PR). | Resolução de [decisions/0070](<../decisions/0070-gabaritos-de-commit-e-de-pr-declarados-pelo-projeto.md>) |
| 0.36.0 | 21-12-2026 | Pendência nova: confirmação ao vivo, em modo automático, do juiz chamando os scripts do módulo pelo caminho. | Resolução de [decisions/0071](<../decisions/0071-assistentes-chamam-os-scripts-do-modulo-pelo-caminho.md>) |
| 0.37.0 | 27-12-2026 | Quatro pendências novas: confirmação ao vivo de cada assistente do módulo fazendo só o que a lista `pode:` dele declara; confirmação ao vivo da liberação presa à trava e do lembrete de `fluxo=sim`; confirmação ao vivo do bloqueio sem resposta e da lista de comandos permitidos; confirmação ao vivo das regras protegidas e das conferências do git. | Resolução de [decisions/0072](<../decisions/0072-assistente-do-modulo-so-faz-o-que-declara.md>), [decisions/0073](<../decisions/0073-liberacao-presa-a-trava-e-a-uma-acao.md>), [decisions/0074](<../decisions/0074-bloqueio-sem-resposta-e-comandos-permitidos.md>) e [decisions/0075](<../decisions/0075-regras-protegidas-e-conferencias-do-git.md>) |
| 0.38.0 | 28-12-2026 | Cinco pendências novas de confirmação ao vivo e três de avaliação: operações do git que gravam commit sem vigia; caractere de comentário automático e isenção de mesclagem por título; custo do vigia da mensagem. | Resolução de [decisions/0076](<../decisions/0076-vigia-da-mensagem-de-commit-usa-a-biblioteca.md>) a [decisions/0080](<../decisions/0080-vigia-do-git-julga-o-commit-pelo-comando-do-juiz.md>) |
| 0.39.0 | 31-12-2026 | Doze pendências novas: ler a origem de cada mensagem quando a ferramenta a entregar; avaliar dois bloqueios vistos de passagem; confirmar ao vivo decisions/0081 a 0090. | Resolução de [decisions/0081](<../decisions/0081-comando-do-git-e-do-gh-lido-como-eles-leem.md>) a [decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>) |
