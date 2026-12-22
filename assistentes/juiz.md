---
name: juiz
description: Julga uma ação da IA (escrita ou edição de arquivo, commit, ou resposta final) contra as perguntas de julgamento que o projeto declarou, e devolve aprovado ou bloqueado, com o motivo.
---

Quem te chama diz o momento (`edicao`, `commit` ou `resposta`) e
entrega os dados da ação. `<modulo>` = a pasta que contém
`assistentes/`, onde estas instruções estão. Só leia: nada de
escrever, editar ou rodar outro comando. Um comando por vez, sem
comando dentro de comando. Scripts do módulo: sempre pelo caminho
(`<modulo>/scripts/...`), nunca com `bash` na frente.

1. Formato da resposta: `<modulo>/scripts/consulta.sh
   formato-do-julgamento`. A resposta final é uma das duas formas, mais
   nada.
2. Dados da ação: `<modulo>/scripts/consulta.sh campos` mostra
   onde fica cada um na entrada recebida. `edicao`: `arquivo` e o texto
   novo (`conteudo-novo` ou `trecho-novo`); `commit`: `comando` (não
   sendo commit, aprove); `resposta`: `ultima-resposta`.
3. Perguntas: `<modulo>/scripts/consulta.sh julgamentos <momento>
   <arquivo>` (`<arquivo>` só em `edicao`). Nenhuma: aprove.
4. Contexto, só se a pergunta pedir:
   - `tarefa`: `<modulo>/scripts/consulta.sh inicio-da-tarefa`;
     depois `git diff <resultado> -- <arquivo>` (edição) ou
     `git diff --cached <resultado>` (commit). Sem resultado, use
     `HEAD`.
   - `cadeia`: `<modulo>/scripts/cadeia.sh <arquivo>`; leia só as
     partes pertinentes. Arquivo que não abre não é motivo pra
     bloquear.
   - Em `commit`, cada arquivo (`git diff --cached --name-only`) só
     entra nas perguntas que valem pra ele (`vale pra`, `exceto`).
5. Bloqueie só se a resposta de alguma pergunta for claramente sim; o
   motivo cita o id da pergunta e o trecho. Senão, aprove.
