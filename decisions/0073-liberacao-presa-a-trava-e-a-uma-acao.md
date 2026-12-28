# 0073 — Liberação presa à trava e a uma ação

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0073 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* `AUTORIZO-TRAVA` libera só a trava que acabou de barrar
uma ação, só naquela ação, uma vez. Ler um artefato `fluxo=sim` deixa
de ser barrado: a pergunta "precisa escrever aqui?" vem depois da
leitura, como lembrete.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-27-autorizo-trava-liberava-tudo-ate-a-mensagem-seguinte>)
e
[findings.md](<../docs/findings.md#2026-12-27-fluxo-sim-so-saia-pela-liberacao-geral>):
uma liberação valia pra toda ação até a mensagem seguinte da pessoa e
abria toda trava liberável, de qualquer tipo -- uma liberação dada pra
ler um arquivo também deixava, na mesma resposta, juntar branch sem
PR, editar sem ler ou trabalhar fora da pasta de tarefa. E a trava de
`fluxo=sim` barrava a leitura com "se precisa escrever, escreva
antes", impossível pra arquivo que já existe (editar exige ter lido):
a única saída era a liberação geral, que assim virava rotina.

Alternativas reais:

- **Frase própria pras travas mais graves (juntar branch, abrir PR,
  trabalhar fora da pasta de tarefa), como já existe pra branch
  protegida** -- descartada: com a liberação presa à trava e à ação,
  nenhuma delas abre por causa de outra; cada uma só abre com a pessoa
  vendo aquele bloqueio. Frase nova é só mais configuração.
- **Liberação gasta no primeiro uso, sem prender à trava** --
  descartada: na mesma ação, a primeira trava que perguntasse gastaria
  a liberação dada pra outra.
- **Liberação presa à trava e à ação, gasta quando a ação passa** --
  escolhida.
- Pra `fluxo=sim`: **frase própria** ou **perguntar só fora de
  ordem** -- descartadas: a pergunta continua valendo a cada leitura,
  e um lembrete depois da leitura a faz sem barrar o que tem que vir
  antes da escrita.

## Decisão

- Trava liberável que barra uma ação da sessão principal fica
  guardada como pendente: qual trava, e qual ação (nome da ação e o
  que ela toca -- arquivo, comando).
- `AUTORIZO-TRAVA: <motivo real>` na mensagem seguinte da pessoa
  libera só a trava pendente, só naquela ação. O aviso diz qual trava
  e qual ação. Sem trava pendente, nada é liberado, e o aviso diz
  isso.
- A liberação se gasta quando a ação passa. Se a mesma ação esbarra
  noutra trava, essa fica pendente e pede outra frase; as liberações
  da mesma ação se somam. Mensagem da pessoa sem a frase apaga
  liberação e trava pendente.
- Trava que nunca aceita a frase (padrão `absoluto=sim`, pasta de
  estado, esquema puro, branch protegida, configuração faltando) não
  fica pendente nem se libera (`block_absoluto`, `lib/common.sh`).
- Assistente nunca é liberado nem deixa trava pendente: quem fala com
  a pessoa é a sessão principal.
- Artefato `fluxo=sim`: a leitura passa; depois dela
  (`depois-da-acao.sh`), a sessão principal recebe "precisa escrever
  aqui? se sim, escreva agora; se não, diga por que na resposta".

## Consequências

- Não sobra nenhum ponto do módulo que libere um grupo de travas de
  uma vez (`is_authorized` saiu).
- Ação que esbarra em várias travas liberáveis pede uma frase por
  trava -- cada uma com a pessoa vendo o bloqueio.
- Sem nenhuma frase, o resultado de toda ação é o mesmo de antes, fora
  a leitura de artefato `fluxo=sim`, que passa a ser liberada.
- Testado num projeto de teste descartável, com uma ferramenta
  inventada, 71 casos tirados dos requisitos:
  - sem frase, mesmo resultado, saída e mensagem da versão anterior,
    pra sessão principal e pra assistente, numa sequência de ações;
  - a liberação vale pra trava e a ação que barraram, uma vez;
  - a mesma trava noutra ação, e outra trava na mesma ação, continuam
    barrando;
  - trava absoluta nunca se libera;
  - sem trava pendente nada se libera;
  - mensagem sem a frase apaga a liberação;
  - frase só citada não libera;
  - assistente não é liberado;
  - duas travas na mesma ação, uma frase cada;
  - fim da resposta;
  - a frase escrita pela IA não libera;
  - `fluxo=sim` lembra depois da leitura e não barra.

  Seis versões do código quebradas de propósito (sem gastar, ignorando
  a ação, ignorando a trava, liberando assistente, trava absoluta
  liberável, liberação geral) foram pegas.
- Confirmação ao vivo numa sessão real pendente -- ver
  [tasks.md](../docs/tasks.md).
