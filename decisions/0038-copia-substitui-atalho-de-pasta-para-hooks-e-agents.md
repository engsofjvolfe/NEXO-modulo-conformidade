# ADR 0038 — Cópia substitui atalho de pasta para hooks e agents

*Em resumo:* `.claude/hooks` e `.claude/agents`, na raiz do projeto
hospedeiro, voltam a ser cópia simples do conteúdo deste módulo (como
antes do ADR-0025), em vez de atalho de pasta (junction/link) --
`scripts/instalar.sh` e `session_start_sync_modulo.sh` agora copiam as
duas, do mesmo jeito que já copiavam `settings.json` e o resto.

## Status

Substituído pelo [ADR-0066](<0066-projeto-chama-o-modulo-nada-copiado.md>).

## Contexto

O ADR-0025 trocou cópia manual por atalho de pasta, de propósito, pra
fechar a divergência entre o clone deste módulo e a raiz do projeto
hospedeiro. Dois problemas concretos, confirmados num projeto
hospedeiro real:

- `scripts/instalar.sh` só sabia criar esse atalho no Windows
  (`cygpath` + `New-Item -ItemType Junction` via PowerShell) -- a
  própria documentação (`COMO-USAR.md`) já registrava isso como
  pendência: em Linux/Mac, o mesmo resultado dependia de trocar o
  comando por `ln -s`, nunca automatizado de verdade.
- Nesse projeto hospedeiro, rodando em Linux, `.claude/hooks` e
  `.claude/agents` da raiz nunca tinham virado atalho de pasta de
  verdade -- continuavam sendo cópia solta de uma instalação antiga,
  sem nenhuma atualização desde então. Exatamente o problema que o
  ADR-0025 queria fechar continuou acontecendo, só que em silêncio,
  porque não havia aviso nenhum de que o atalho não tinha sido criado.

Alternativas reais consideradas:

- **Automatizar `ln -s` como alternativa pro Linux/Mac dentro de
  `scripts/instalar.sh`** -- descartada: resolveria só a instalação
  inicial; qualquer sessão que precisasse recriar esse link (projeto
  movido de lugar, link apagado por engano) continuaria dependendo de
  rodar o instalador nesse ambiente específico de novo, manualmente.
- **Manter atalho de pasta como alvo, documentando melhor o passo
  manual em Linux/Mac** -- descartada: não resolve quem já instalou
  sem saber do passo extra, nem cobre o caso de o link ser apagado
  depois por qualquer motivo.
- **Cópia simples, repetida a cada início de sessão, igual ao resto
  dos itens que `session_start_sync_modulo.sh` já mantém em dia** --
  escolhida: mesmo mecanismo já comprovado (nenhum privilégio
  especial, nenhuma ferramenta externa, funciona igual em qualquer
  sistema operacional); o preço -- uma edição feita direto na cópia da
  raiz, em vez de na pasta deste módulo, não se propaga sozinha -- já
  é o mesmo preço que todo outro item copiado (settings.json, scripts,
  etc.) sempre pagou, nunca foi problema registrado antes.

## Decisão

`scripts/instalar.sh`: removida `criar_atalho_pasta` (função que
criava a junction); `.claude/hooks` ganha cópia item a item, pulando
`state/` (dado de execução exclusivo de cada projeto hospedeiro,
nunca o mesmo conteúdo do módulo); `.claude/agents` entra na mesma
lista de cópia simples do resto.

`session_start_sync_modulo.sh`: mesmo tratamento -- `.claude/hooks`
primeiro (cópia item a item, pulando `state/`), `.claude/agents` na
lista `SYNC_TARGETS` com o resto.

ADR-0025 marcado como substituído por este (campo Status), conteúdo
original mantido, sem reescrever o raciocínio histórico.

## Consequências

- `bash -n` sem erro em `scripts/instalar.sh` e
  `session_start_sync_modulo.sh`.
- Projeto hospedeiro onde o problema foi encontrado: `.claude/hooks` e
  `.claude/agents` da raiz passam a ser cópia de verdade do conteúdo
  final deste módulo (confirmado por comparação arquivo a arquivo),
  fechando a divergência que já existia havia meses sem ninguém notar.
- Teste ao vivo do fluxo completo (`scripts/instalar.sh` do zero, num
  projeto de teste separado em Linux/Mac, confirmando que as duas
  pastas chegam com o conteúdo certo sem precisar de `ln -s` manual)
  ainda pendente -- ver `tasks.md`.
