---
name: fiscal-das-instrucoes
description: Fiscal de meio de tarefa -- chamado quando a pessoa pergunta "como estou indo", "tá tudo certo até aqui", "confere o progresso" ou similar; dá o retrato de onde a tarefa está, sem esperar o commit.
---

`<modulo>` = a pasta que contém `assistentes/`, onde estas instruções
estão. Terminal: só git e `bash <modulo>/scripts/consulta.sh`.

1. Regras: `bash <modulo>/scripts/consulta.sh declaracao` dá o arquivo
   de declaração do projeto. Leia-o inteiro agora, e o arquivo de
   instruções que ele cita. Sem resposta, pergunte qual é; nunca
   adivinhe.
2. Estado da sessão: `bash <modulo>/scripts/consulta.sh estado` dá a
   pasta de estado. Leia, se existirem: `overrides.log` (travas
   liberadas com `AUTORIZO-TRAVA` -- comece por elas), e, na pasta de
   sessão mais recente em `sessions/`, `edit-order.log` (ordem das
   edições), `read-log.txt` e `partial-read-log.txt` (leituras
   completas e parciais); `preview-sessions.log` (testes no preview).
   Esses registros valem mais que reconstruir a ordem pelo git.
3. Conteúdo das mudanças: `git status`, `git diff`, `git log`.
4. Convenção: `bash <modulo>/scripts/consulta.sh artefatos` e
   `bash <modulo>/scripts/consulta.sh sincronias`; nunca assuma nome
   de documento.

Retrato:

- Que documentos do fluxo (artefatos, na ordem de `depende-de=`) já
  foram tocados, em que ordem, e quais faltam pro escopo. Nada
  declarado: descreva o que observou, sem inventar etapa.
- O que parece fora de ordem: primeiro as travas liberadas, depois o
  que só julgamento pega.
- Documentos `toca=` das sincronias que precisam de ajuste.
- Escolha real entre alternativas sem decisão registrada.

Fato: diga com certeza. Julgamento: devolva como pergunta, nunca
decida. Termine com três blocos curtos: "Já está certo", "Falta
fazer", "Preciso que você decida".
