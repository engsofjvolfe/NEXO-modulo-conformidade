# ADR 0040 — Motor de artefatos com template de caminho e dependência

*Em resumo:* `artefato:` (bloco
`<!-- conformidade-artefatos-inicio/-fim -->`) generaliza a cascata
fixa concept → architecture → schemas → implementação (antes hardcoded
em `pre_edit_safety.sh` item 5 e `pre_commit_hygiene.sh` item 5) numa
declaração de projeto: template de caminho com um único `{escopo}`,
dependência (`depende-de=`) entre ids livres, catálogo (`/**`) pro que
sobra. A mesma mudança fecha um vazamento de frescor confirmado nesta
rodada: a chave de leitura usada pra medir "o pai já foi relido" era só
o nome do arquivo (`basename`), não o caminho completo -- ver achado em
`findings.md`.

## Status

Aceito.

## Contexto

A cascata de dependência entre documentos de um módulo (concept antes
de architecture, antes de schemas, antes de código) estava escrita
direto no código deste módulo, com nome de pasta/documento fixo
(`concept.md`, `architecture.md`, `schemas/`) -- qualquer projeto
hospedeiro que organizasse os próprios artefatos de forma diferente
(outro nome, outra ordem, outra quantidade de etapa) não tinha como
usar o mecanismo sem editar o código deste módulo, quebra direta do
agnosticismo já seguido pelas demais partes do sistema (ver
decisions/0028, lista de leitura obrigatória).

Ao implementar a chave de frescor do pai (`artefato_pai_nao_fresco`),
achado confirmado: `post_read_track.sh` registrava a leitura completa
de um arquivo só pela chave de `basename` (nome do arquivo, sem a
pasta) -- dois arquivos de nomes iguais, em escopos (pastas) diferentes
do mesmo projeto, "emprestavam" frescor um do outro. Corrigido junto,
nesta mesma ADR, por ser a mesma peça (chave de dependência).

Alternativas reais consideradas:

- **Lista fixa de nomes de etapa** (`concept`, `architecture`,
  `schemas`, `codigo`), configurável por constante -- descartada:
  continua nomeando etapa fixa, incompatível com projeto que use outra
  quantidade ou outro nome de etapa.
- **Template de caminho com `{escopo}` e `depende-de=` entre ids
  livres, sem nome de etapa fixo nenhum** -- escolhida: qualquer
  quantidade, qualquer nome, qualquer ordem de dependência (inclusive
  mais de um pai direto, via lista em `depende-de=`), decidida
  inteiramente pelo projeto hospedeiro.
- **Arbitrar automaticamente "qual template é mais específico"
  quando dois templates batem no mesmo caminho** -- descartada:
  exigiria uma noção de especificidade que o módulo não tem como
  inferir sozinho; contrato explícito de ordem de declaração ("primeiro
  que bate vence") escolhido no lugar -- ver Riscos em `tasks.md`.

## Decisão

`lib/convencao.sh` ganha `artefatos_linhas`, `artefato_id`,
`artefato_linha_por_id`, `artefato_e_comando`, `artefato_regex_caminho`
(`{escopo}` → grupo de captura, `/**` final → catálogo), `artefato_casar_caminho`,
`artefato_casar_comando`, `artefato_caminho_resolvido`, `artefato_pais`,
`artefato_pai_nao_fresco` -- esta última usando sempre
`leitura_bytes.$(path_key <caminho-completo-resolvido>)` como chave,
nunca `basename`. `post_read_track.sh` para de gravar a chave por
`basename` (as duas linhas, síntese por ação e por bytes);
`post_edit_track.sh` troca o `case` fixo de caminho por nome de etapa
por uma chamada a `artefato_casar_caminho`, gravando
`edicao.$(path_key <caminho>)` sempre (peça 6) e `edicao.<escopo>.<id>`
quando um artefato casa (peças 3/4/7). `pre_edit_safety.sh` (itens 4/5
fundidos) e `pre_commit_hygiene.sh` (item 5) chamam a mesma
`artefato_pai_nao_fresco`, nunca uma cópia própria.

## Consequências

- `bash -n` sem erro em `lib/common.sh`, `lib/convencao.sh`,
  `pre_edit_safety.sh`, `pre_commit_hygiene.sh`, `post_edit_track.sh`,
  `post_read_track.sh`.
- Projeto hospedeiro sem bloco `artefatos` declarado: nenhuma
  dependência é exigida -- `artefato_pai_nao_fresco` devolve vazio
  sempre (sem match).
- O mecanismo universal "qualquer `.md` citado por nome solto no texto
  novo" (item 4 antigo de `pre_edit_safety.sh`) deixa de existir --
  citação só importa quando o próprio arquivo editado é, ele mesmo, um
  artefato com `depende-de=` declarado.
- Teste ao vivo, numa sessão nova dentro de um projeto hospedeiro real
  com blocos `artefatos` declarados, ainda pendente -- ver `tasks.md`.

## Nota de acompanhamento, 21-12-2026

*Em resumo:* a regra "texto que cita outro documento exige ter lido esse documento" volta, agora como declaração opcional do projeto (`tipo=citacao-exige-leitura`), nunca fixa no módulo.

*Em detalhe técnico:* a leitura é procurada pelo caminho resolvido (pasta do arquivo editado, pasta de trabalho, caminho como escrito) antes de aceitar qualquer arquivo lido com o mesmo nome -- ver [decisions/0061](<0061-nenhuma-regra-de-projeto-no-codigo-do-modulo.md>).
