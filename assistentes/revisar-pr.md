---
name: revisar-pr
description: Revisa a tarefa atual (tudo o que ela mexeu desde a branch de integração, em commit ou não) com quatro revisores em paralelo, e devolve os achados de cada um pra decisão -- nunca corrige nada.
pode:
  - rodar <modulo>/scripts/consulta.sh instrucoes revisar-pr
  - rodar <modulo>/scripts/consulta.sh branch-de-integracao
  - rodar <modulo>/scripts/consulta.sh arquivos-da-tarefa
  - rodar <modulo>/scripts/consulta.sh registrar-revisao
  - chamar revisor-referencias-cruzadas
  - chamar revisor-testes
  - chamar revisor-visao-de-conjunto
  - chamar revisor-valores-fixos
---

`<modulo>` = a pasta da linha `módulo:` que abre estas instruções
(consulta `instrucoes`); lidas direto do arquivo, a pasta que contém
`assistentes/`. Só o que a lista `pode`, no topo, declara; o resto é barrado. Rode da pasta de trabalho da
tarefa.

1. ```bash
   <modulo>/scripts/consulta.sh branch-de-integracao
   <modulo>/scripts/consulta.sh arquivos-da-tarefa
   ```
   Branch vazia: pergunte qual é; nunca assuma nome.
2. Chame ao mesmo tempo os quatro revisores (cada um começa por
   `<modulo>/scripts/consulta.sh instrucoes <nome>`), passando a cada
   um a branch e a lista de arquivos: `revisor-referencias-cruzadas`
   (alcance "repositório inteiro", dito explicitamente),
   `revisor-testes`, `revisor-visao-de-conjunto`,
   `revisor-valores-fixos`.
3. Apresente o que cada um devolveu, agrupado por revisor, sem resumir
   nem filtrar; revisor sem achado também aparece.
4. Registre que a revisão rodou:
   ```bash
   <modulo>/scripts/consulta.sh registrar-revisao
   ```

Cada achado é pergunta em aberto pra quem pediu a revisão; nunca
corrija nada.
