# 0060 — Junção das duas versões paralelas do módulo numa só

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0060 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o módulo existia em duas versões paralelas, nenhuma
juntada na versão principal, com os mesmos números de decisão usados
pra coisas diferentes. As duas viram uma só. A lógica dos ganchos vem
da versão que já tirava toda regra de projeto do código; da outra
entram as melhorias que só ela tinha. Os dois verificadores que liam a
conversa inteira saem; todo o resto que já protegia continua.

## Status

Aceito.

## Contexto

Duas linhas de trabalho partiram do mesmo ponto (`ab05cdd`) sem
nenhuma referência uma à outra:

- `convencao-generica-peca-projeto` (decisions/0039 a 0057 desta
  versão): nove peças de declaração, dois despachantes (um por evento),
  revisores de PR que descobrem a convenção sozinhos, mensagem de
  commit nativa lida da declaração, e todo gancho de julgamento trocado
  por subagente chamado a mando de script (auditor final lendo a
  conversa em pedaços; conteúdo repetido).
- `generaliza-projeto-hospedeiro` (três decisões, numeradas 0039 a
  0041 nela): a mesma biblioteca de peças (`lib/convencao.sh`, quase
  idêntica), mas ligada a só parte dos scripts -- várias regras de um
  projeto específico continuavam fixas no código --, mais três
  melhorias que a outra não tinha: tradutores do formato de entrada da
  ferramenta de IA (`hook_*`), leitura do corpo do PR em arquivo
  (`--body-file`), correção de caminho absoluto em
  `resolve_path_string`, e a pergunta ao ler um artefato `fluxo=sim`.
  Mantinha os verificadores tipo `agent` do fim da resposta, inclusive
  os dois que liam a conversa inteira.

Regras de quem conduz o trabalho, valendo pra esta junção: nenhum
agente lê a conversa; julgamento nunca vira script -- fica com um
agente que faz uma parte pequena, ou vira pergunta à pessoa; nada que
já protegia é retirado, exceto os ganchos que liam a conversa; o
projeto que usa o módulo só guarda configuração, nunca carrega o
módulo.

Alternativas reais:

- **Base na versão `generaliza-projeto-hospedeiro`, trazendo da outra
  o que faltava** -- descartada: obrigaria reescrever, script por
  script, a ligação das peças que a outra já tinha feito e testado, e
  continuaria com regras de projeto fixas no código.
- **Base na versão `convencao-generica-peca-projeto`, trazendo da
  outra as melhorias que só ela tinha** -- escolhida: a parte grande
  (peças ligadas em todo lugar, despachantes) já existia e tinha teste;
  o que faltava era pequeno e localizado.
- **Manter as duas** -- descartada: as duas mexem nos mesmos arquivos e
  usam os mesmos números de decisão pra coisas diferentes.

## Decisão

- Lógica dos ganchos: a da versão `convencao-generica-peca-projeto`
  (despachantes, peças ligadas em todo lugar), com os tradutores
  `hook_*` no lugar de toda leitura direta do formato de entrada.
- Entram da outra versão: tradutores `hook_*` e `HOST_PROJECT_DIR`
  (decisions/0058), corpo do PR em arquivo (decisions/0059), caminho
  absoluto em `resolve_path_string`, pergunta ao ler artefato
  `fluxo=sim`, atalho de arquivo (não só pasta) em worktree.
- Saem: os dois verificadores do fim da resposta que liam a conversa
  inteira ("verificação geral" e "auditor final"), tanto na forma de
  gancho tipo `agent` quanto na forma de subagente cobrado por script
  (`stop_auditor_final_check.sh`, `.claude/agents/auditor-final.md`);
  e a cobrança, por script, de subagente pra conteúdo repetido.
- Julgamento continua com gancho tipo `agent`, configurado pelo próprio
  projeto (texto da pergunta é regra do projeto, nunca do módulo) --
  inclusive o de termo técnico, que olha só a última resposta.
- Numeração: as decisões da versão escolhida mantêm o número (0039 a
  0057); da outra, 0040 e 0041 viram 0058 e 0059; a 0039 dela sai --
  o conteúdo é o mesmo das decisões 0039 a 0047, 0052 e 0053, mais
  detalhadas. O histórico das duas linhas fica preservado no git,
  pela mesclagem das duas.
- Tudo que precisa achar a biblioteca do módulo (assistentes de
  revisão, ganchos nativos do git) procura primeiro pelo marcador
  `.claude/conformidade-caminho` -- o projeto pode chamar os ganchos
  direto da pasta do módulo, sem cópia.

## Consequências

- Teste isolado contra um projeto hospedeiro de mentira, com a mesma
  estrutura de pastas e a mesma lista de declaração do projeto de
  origem: 48 casos, todos passando (leitura obrigatória, documento
  imutável mesmo autorizado, portões de pergunta liberados pela frase,
  sincronia, último do escopo, padrões de commit, branch protegida com
  a frase padrão e com a frase declarada pelo projeto, corpo de PR em
  arquivo, gancho nativo de commit, lembretes, remoção de worktree).
- Os ganchos tipo `agent` que abrem arquivo ainda passam pelas mesmas
  travas da sessão principal -- pendência em [tasks.md](../docs/tasks.md).
- [decisions/0056](<0056-dois-ganchos-de-julgamento-removidos-por-inutilidade.md>)
  e [decisions/0057](<0057-ganchos-de-julgamento-restantes-chamam-subagente-real.md>)
  ficam substituídas por esta.
