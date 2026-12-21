# 0067 — Assistente só lendo passa pelas travas de leitura

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0067 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* quando quem chama a ferramenta é um assistente
(subagente, ou o verificador de um gancho tipo `agent`), e não a sessão
principal, a leitura obrigatória, a leitura parcial e a pergunta de
etapa do fluxo deixam ele ler à vontade -- ler não muda nada. Tudo que
muda arquivo, e todo comando, continua passando pelas mesmas travas. A
leitura feita por um assistente nunca conta como leitura da sessão
principal. Como o verificador só pode rodar comando já liberado, cada
projeto libera, na própria configuração, os comandos de leitura do git
que os julgadores dele usam.

## Status

Aceito.

## Contexto

Achado em
[findings.md](<../docs/findings.md#2026-12-21-verificadores-agent-barrados-pelas-travas-do-proprio-modulo>):
os verificadores tipo `agent` não conseguiam abrir arquivo nem rodar
comando, porque as travas do módulo tratavam cada um como uma sessão
que ainda não tinha lido nada. Pela documentação oficial do Claude
Code: quando um subagente usa uma ferramenta, os ganchos configurados
disparam como na conversa principal, e a entrada traz `agent_id` e
`agent_type`, que identificam o subagente; o verificador de um gancho
tipo `agent` é um subagente, e roda no modo `dontAsk` -- comando que
precisaria de aprovação é negado.

Alternativas reais:

- **Liberar só o verificador de gancho tipo `agent`, separado de
  qualquer outro subagente** -- descartada: a documentação não traz
  campo nenhum que separe os dois; e o que se libera é só ler.
- **Liberar toda chamada vinda de assistente** -- descartada: um
  assistente que escreve ou roda comando ficaria sem trava.
- **Fazer o verificador herdar as leituras da sessão principal** --
  descartada: não há ligação documentada entre os dois; e a leitura do
  assistente passaria a contar como da sessão principal.
- **Assistente só lendo passa; a leitura dele nunca conta pra sessão
  principal; cada projeto libera os comandos de leitura do git dos
  próprios julgadores** -- escolhida.

## Decisão

- `lib/common.sh`: tradutor `hook_agent_id` (campo `agent_id` da
  entrada).
- `dispatch_pretooluse.sh`, seção 1: chamada com `agent_id` e
  ferramenta `Read`, `Grep` ou `Glob` passa direto -- sem leitura
  obrigatória, sem frescor de leitura parcial, sem a pergunta de
  `fluxo=sim`. Comando `git` já passava pela leitura obrigatória;
  qualquer outro comando, e toda edição, seguem barrados como antes.
- `dispatch_posttooluse.sh`, seção 2: leitura com `agent_id` não é
  registrada na síntese da sessão.
- `settings_do_projeto` (`lib/common.sh`) não leva `permissions` pro
  projeto: permissão é sempre configuração de cada projeto. O
  `.claude/settings.json` do repositório do módulo libera
  `git merge-base`, `git diff`, `git cat-file`, `git log` e `git show`
  pro julgamento de commit dele; o projeto de origem libera os mesmos
  no dele. Os julgadores rodam um comando git por vez, sem comando
  dentro de comando.

## Consequências

- Teste pelo despachante inteiro, projeto de teste com leitura
  obrigatória e artefato `fluxo=sim`, mesmo `session_id` pra sessão
  principal e assistente (o pior caso), nove casos certos: a sessão
  principal continua barrada antes da leitura obrigatória; o
  assistente lê outro arquivo, um documento de etapa do fluxo e um
  trecho de arquivo, e consulta o git; o assistente continua barrado
  pra outro comando e pra escrever; a leitura do assistente não libera
  a sessão principal; a leitura da própria sessão principal libera.
- `settings_do_projeto` gera o `settings.json` do projeto sem
  `permissions` e sem gancho de julgamento.
- Confirmação ao vivo pendente: o verificador de um gancho tipo
  `agent` trazendo `agent_id` nas próprias chamadas (a documentação
  garante pra subagentes, sem mostrar o caso do verificador) -- ver
  [tasks.md](../docs/tasks.md).
