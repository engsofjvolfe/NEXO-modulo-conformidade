# 0076 — O vigia da mensagem de commit usa a biblioteca e confere a mensagem que o git grava

| Campo | Valor |
|---|---|
| Módulo | Conformidade |
| Documento | Decisions — 0076 |
| Licença | Todos os direitos reservados — ver [LICENSE](../LICENSE) |

*Em resumo:* o vigia do git que confere a mensagem de commit deixa de ter
um leitor próprio das regras e usa o mesmo do resto do módulo. Com isso
valem nele todas as formas de padrão, inclusive "qualquer emoji". E o
corpo da mensagem é conferido a partir da segunda linha, como o git a
grava.

## Status

Aceito.

## Contexto

Achados em
[findings.md](<../docs/findings.md#2026-12-28-emoji-na-mensagem-de-commit-passava-pelo-vigia-do-git>)
e
[findings.md](<../docs/findings.md#2026-12-28-segunda-linha-da-mensagem-ficava-fora-da-forma-do-corpo>):
`scripts/hooks/commit-msg` lia a peça 5 com um leitor próprio
([decisions/0049](<0049-commit-msg-nativo-generalizado-exceto-estrutura-de-bullets.md>)),
que comparava `valor=` como expressão comum -- `@emoji` virava o texto
literal "@emoji" -- e só conhecia `tipo=proibido`. O corpo começava na
terceira linha. O motivo do leitor próprio (não depender de `jq`) já não
vale: as checagens de padrão da biblioteca não usam `jq`, e os outros
três vigias já a usam
([decisions/0069](<0069-vigias-do-git-acham-a-biblioteca-pela-propria-pasta.md>)).

Alternativas reais:

- **Manter o leitor próprio e só tratar `@emoji` e a linha 2** --
  descartada: continuaria divergindo da biblioteca, que é o risco que
  0049 aceitou e que virou o defeito relatado.
- **Chamar `read_input`** -- descartada: o vigia do git não recebe
  entrada de ferramenta e passaria a exigir `jq`.
- **Tirar as linhas de comentário de toda a mensagem, decidindo pelo
  editor** -- descartada: o vigia não sabe se houve editor
  (`GIT_EDITOR=:` aparece também quando o editor do ambiente é `:`), e
  num commit sem editor o git grava a linha de comentário.
- **Biblioteca pela própria pasta, sem `read_input`, e a mensagem como o
  git vai gravar** -- escolhida.

## Decisão

- `commit-msg` acha a biblioteca pela própria pasta, dá `source` nos
  dois arquivos e chama `iniciar_pelo_git`. O leitor próprio sai.
- Veredito por `padrao_ids_por_superficie` e `padrao_checar`, sem
  `AUTORIZO-TRAVA` (o vigia do git não tem sessão): valem `@emoji`,
  `tipo=exigido-se`, `ignorar-maiusculas=` e `motivo=`, que vira a
  mensagem da recusa.
- O texto conferido é calculado num lugar só, cortado na linha de
  tesoura do `git commit -v`:
  - `commit-mensagem`: a mensagem inteira, com as linhas de comentário;
  - `commit-titulo`: a primeira linha não vazia sem comentário;
  - `commit-corpo-linha`: cada linha depois do título, a partir da
    segunda, sem comentário.
  As linhas de comentário saem pelo próprio git (`git stripspace`, que
  segue `core.commentChar`).
- A forma linha a linha com `ate=` vira `padrao_checar_linhas`
  (`lib/convencao.sh`, peça 5); `ignorar-maiusculas=sim` vale também pro
  `ate=`. A recusa cita a linha que viola.
- A isenção de mesclagem da forma do corpo continua pelo título.

## Consequências

- Linha do corpo que começa com o caractere de comentário, num commit
  sem editor, o git grava e o vigia trata como comentário: fica fora do
  título e do corpo e continua em `commit-mensagem`.
- Com `core.commentChar=auto`, o vigia só enxerga `#` e pode barrar por
  engano (ver
  [pitfalls.md](<../docs/pitfalls.md#2026-12-28-core-commentchar-auto-so-e-decidido-dentro-do-commit>)).
- Custo medido: cerca de 263 ms por commit, contra 117 ms antes (3
  padrões, máquina ocupada), porque cada função relê o bloco de padrões.
- Testado num projeto de teste descartável, com uma ferramenta
  inventada: na bateria do grupo, 531 casos, a versão anterior falha em
  213, cada defeito relatado reproduzido; 55 versões do código quebradas
  de propósito, todas pegas.
- Bateria final, rodada depois de juntar todos os itens, num projeto de teste descartável com uma ferramenta inventada: 251 casos (15 de reprodução, 59 de comportamento, 7 de controle, 156 gerados com o esperado calculado pela construção de cada caso e 14 iguais à versão anterior), todos certos; a versão anterior falha em 123, só nos casos dos itens. 39 de 39 versões do código quebradas de propósito foram pegas.
- Confirmação ao vivo num projeto hospedeiro pendente -- ver
  [tasks.md](../docs/tasks.md).
