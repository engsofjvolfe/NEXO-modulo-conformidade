# 0071 — Assistentes chamam os scripts do módulo pelo caminho, sem `bash`

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0071 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* os assistentes do módulo (juiz, revisão de PR, revisores,
fiscal) chamam os dois scripts de consulta pelo caminho deles, sem o
programa `bash` na frente. Assim o projeto autoriza esses dois scripts
com uma regra estreita, que continua valendo quando a ferramenta de IA
desliga as autorizações amplas -- e o juiz não fica sem as perguntas que
confere.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-juiz-sem-consulta-no-modo-automatico>):
o juiz roda num modo que só aceita comando autorizado de antemão. As
instruções dele mandavam chamar `bash <modulo>/scripts/consulta.sh ...`,
e o projeto autorizava `bash <caminho>/scripts/consulta.sh *` --
interpretador seguido de qualquer argumento. Há ferramenta de IA que
desliga esse tipo de autorização num modo automático (regra ampla, que
permite rodar qualquer código) -- confirmado na documentação oficial de
uma delas. Sem a consulta, o juiz
não sabia o formato da resposta nem as perguntas, e julgava pela metade
ou bloqueava por falta de verificação.

Alternativas reais:

- **O projeto autoriza cada consulta escrita por inteiro, sem
  curinga** -- descartada como solução única: as consultas que levam
  nome de arquivo (perguntas do momento de edição; cadeia do fluxo de um
  arquivo) não têm forma fixa pra autorizar de antemão.
- **O juiz lê a declaração do projeto direto, sem script** --
  descartada: as perguntas e o formato saem da biblioteca do módulo
  (filtro por momento e por arquivo), não do texto cru da declaração.
- **Desligar o modo automático** -- descartada: escolha de quem conduz
  a sessão, nunca do módulo.
- **Chamar os scripts pelo caminho, sem `bash`** (os dois já são
  executáveis no repositório) -- escolhida.

## Decisão

- Os sete arquivos de `assistentes/` mandam chamar
  `<modulo>/scripts/consulta.sh ...` e `<modulo>/scripts/cadeia.sh ...`
  pelo caminho; o juiz ganha a instrução explícita de nunca pôr `bash`
  na frente.
- `MANUAL.md` (seções 3 e 5) ensina o projeto a autorizar os dois
  scripts pelo caminho completo, com qualquer argumento depois, nunca
  na forma `bash <script> *`.

## Consequências

- `ganchos/antes-da-acao.sh` (seção 1) já reconhecia a chamada sem
  `bash` como consulta do módulo feita por assistente -- nenhuma
  mudança de código.
- Os dois scripts rodam direto numa instalação real do módulo (pasta
  montada sem proibição de execução), conferido chamando
  `consulta.sh formato-do-julgamento` pelo caminho: resposta certa,
  código de saída 0.
- Numa sessão real de um projeto que usa o módulo, em modo automático,
  com a consulta do fim da
  resposta autorizada por inteiro, sem curinga, o juiz do fim da
  resposta passou a conferir sem aviso de comando negado -- confirma a
  causa.
- Confirmação ao vivo da chamada pelo caminho, nos três momentos
  (edição, commit, fim de resposta), pendente -- ver
  [tasks.md](../docs/tasks.md).
