# Scripts

<!-- doc-type: readme -->

Ferramentas de apoio ao repositório onde este projeto está instalado.

## Mensagem de commit e commit direto

`hooks/commit-msg` confere a mensagem de cada commit pelos padrões que o
projeto declara (peça 5 de `COMO-USAR.md`) e, com o comando do juiz
declarado (`juiz:`, peça 12), as perguntas de julgamento do commit (peça
13). `hooks/pre-commit` barra commit direto numa branch protegida (peça
8): ela só recebe conteúdo por `merge --no-ff`.

`consulta.sh chamada-do-juiz <momento>` mostra o texto que chama o juiz
do módulo, pra ligar o verificador da ferramenta de IA.

Os vigias acham a biblioteca do módulo (`ganchos/lib/`) pela própria
pasta; sem ela, barram o commit, o envio ou o rebase, dizendo onde
procuraram (ver
[decisions/0087](<../decisions/0087-vigias-do-git-barram-sem-a-biblioteca.md>)).
`hooks/pre-commit` confere também o conteúdo de todo commit pelos padrões
que o projeto declara pros arquivos
([decisions/0089](<../decisions/0089-conteudo-do-commit-conferido-pelo-vigia-do-git.md>)),
e `hooks/commit-msg`, ao aprovar um commit, anota as chaves dele na pasta de
estado, pra a conferência pelo efeito saber que ele passou pelos vigias
([decisions/0090](<../decisions/0090-o-que-muda-de-verdade-conferido-pelo-efeito.md>)).

## Verificação de versão

`hooks/pre-commit` avisa, antes de um commit acontecer, quando um
documento com campo de versão reconhecido (a tabela "Versão" no
cabeçalho de qualquer arquivo markdown que siga esse formato, ou
`schema_version` num arquivo `*.schema.json`) mudou de conteúdo sem a
própria versão subir junto. Não decide qual versão nova usar — quem
decide é sempre quem está commitando, seguindo SemVer; o hook só avisa
que a decisão está pendente, e bloqueia o commit até ela ser tomada (ou
até o commit ser refeito com `git commit --no-verify`, pra mudança
puramente cosmética, sem troca de sentido).

ADR individual (`decisions/000N-titulo.md`) fica de fora de propósito
— não leva versão própria, o histórico dela é o campo Status
(substituído pelo ADR-NNNN).

### Instalação

Rodar uma vez, em qualquer worktree (a configuração vale pro
repositório inteiro, todas as worktrees compartilham):

```
scripts/instalar-hooks.sh
```

## Licença

Todos os direitos reservados — ver [LICENSE](../LICENSE).
