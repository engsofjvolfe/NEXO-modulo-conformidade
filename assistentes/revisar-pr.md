---
name: revisar-pr
description: Revisa a tarefa atual (tudo o que ela mexeu desde a branch de integração, em commit ou não) com quatro revisores em paralelo, e devolve os achados de cada um pra decisão -- nunca corrige nada.
---

`<modulo>` = a pasta que contém `assistentes/`, onde estas instruções
estão. Rode da pasta de trabalho da tarefa.

1. ```bash
   bash <modulo>/scripts/consulta.sh branch-de-integracao
   bash <modulo>/scripts/consulta.sh arquivos-da-tarefa
   ```
   Branch vazia: pergunte qual é; nunca assuma nome.
2. Chame ao mesmo tempo os quatro revisores (instruções em
   `<modulo>/assistentes/`), passando a cada um a branch e a lista de
   arquivos: `revisor-referencias-cruzadas` (alcance "repositório
   inteiro", dito explicitamente), `revisor-testes`,
   `revisor-visao-de-conjunto`, `revisor-valores-fixos`.
3. Apresente o que cada um devolveu, agrupado por revisor, sem resumir
   nem filtrar; revisor sem achado também aparece.
4. Registre que a revisão rodou:
   ```bash
   bash <modulo>/scripts/consulta.sh registrar-revisao
   ```

Cada achado é pergunta em aberto pra quem pediu a revisão; nunca
corrija nada.
