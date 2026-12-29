# 0078 — Projeto novo começa dentro das regras, sem nome de remoto fixo

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0078 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* num projeto sem nenhum commit, o primeiro commit passa,
mesmo na branch estável. A pasta de tarefa nasce da branch de integração
do remoto quando ela existe lá, e da local quando não existe ou quando
não há remoto. Nenhum nome de remoto fica escrito no módulo.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-28-projeto-novo-sem-commit-nao-comecava-dentro-das-regras>):
o primeiro commit do repositório era tratado como commit direto e só
passava com a frase da pessoa; `criar-pasta-de-tarefa.sh` buscava a
branch de integração em `origin` e parava se ela não existisse lá. O nome
`origin` estava fixo também em `depois-de-entrar-na-pasta-de-tarefa.sh`,
na seção 3b, em `tarefa_inicio` e em `branch_integracao_da_tarefa`.

Alternativas reais:

- **Criar sozinho a branch de integração quando faltar** -- descartada:
  efeito colateral de pedir uma pasta; o gancho diz o caminho.
- **Primeiro commit só vazio** -- descartada: com a pasta de tarefa
  exigida, a IA já não escreve na pasta principal; o primeiro commit só
  leva o que a pessoa pôs ali.
- **Primeiro commit livre, ponta da branch pelo remoto da própria branch,
  e a local como reserva** -- escolhida.

## Decisão

- Sem `HEAD`, o commit não é direto em história nenhuma
  (`commit_direto_em_branch_protegida`): o primeiro commit de um
  repositório é o único commit direto aceito numa branch protegida,
  pelos dois lados.
- `remoto_da_branch` (`lib/convencao.sh`, peça 8): o remoto configurado
  na própria branch (se não for `.`); senão, o único remoto com cópia
  dela; senão, o único remoto do repositório; senão, nenhum.
  `copia_remota_da_branch` dá `<remoto>/<branch>`.
- `ponta_da_branch`: com remoto, consulta se a branch existe lá; se
  existe, busca e usa a cópia (garantia antiga de nunca nascer
  atrasada); se não existe, usa a local; se o remoto não responde,
  falha. Sem remoto, usa a local. Usada por `criar-pasta-de-tarefa.sh` e
  `depois-de-entrar-na-pasta-de-tarefa.sh`.
- `criar-pasta-de-tarefa.sh` recusa, dizendo o caminho dentro das
  regras: repositório sem commit (primeiro commit, depois
  `git branch <integração> <atual>`); branch de integração inexistente
  (como criá-la a partir da estável e, havendo remoto, como enviá-la);
  remoto que não responde. Nunca cria commit nem branch.
- Seção 3b ("worktree pode nascer desatualizada"), `tarefa_inicio` e
  `branch_integracao_da_tarefa` usam o mesmo remoto; sem remoto, a ref
  local é a única cópia e nada barra.

## Consequências

- Branch órfã com nome de branch protegida: o primeiro commit dela
  também passa, pelo mesmo critério.
- Remoto sem regra de busca, ou `branch.<nome>.remote` com endereço:
  a criação recusa como falha de remoto.
- Na bateria do grupo, 531 casos, com o começo inteiro de um projeto novo, sem remoto, com remoto sem a branch de integração, com remoto de outro nome e com remoto inacessível; 55 versões quebradas de propósito, todas pegas. Bateria final, rodada depois de juntar todos os itens, num projeto de teste descartável com uma ferramenta inventada: 251 casos (15 de reprodução, 59 de comportamento, 7 de controle, 156 gerados com o esperado calculado pela construção de cada caso e 14 iguais à versão anterior), todos certos; a versão anterior falha em 123, só nos casos dos itens. 39 de 39 versões do código quebradas de propósito foram pegas.
- Confirmação ao vivo num projeto hospedeiro pendente -- ver
  [tasks.md](../docs/tasks.md).
