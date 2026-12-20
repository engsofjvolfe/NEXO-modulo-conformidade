# ADR 0054 — Mitigação mecânica da lacuna entre edição de código e escolha real

*Em resumo:* a lacuna entre conformidade real e conformidade-proxy,
registrada em `tasks.md` ("Avaliar a lacuna entre conformidade real e
conformidade-proxy"), fica mitigada ao máximo que dá pra mecanizar --
nunca eliminada por completo, limite reconhecido por escrito em
`concept.md`. Fecha a pendência, apontando pra esta ADR.

## Status

Aceito.

## Contexto

O portão de julgamento "escolha real sem decisão registrada" (peça 7,
hoje acionado pelo gancho `agent` de `Write|Edit`, julgamento A) só
dispara quando um ARTEFATO DE DOCUMENTO é editado no mesmo escopo --
`concept.md`/`architecture.md`/`schemas/`, por exemplo. Uma escolha
real entre alternativas tomada só dentro do código, sem nenhum
documento tocado junto, nunca aciona a pergunta. `tasks.md` já
reconhecia, corretamente, que isso "provavelmente não se fecha com
mais uma peça igual às sete [hoje nove] existentes" -- exigiria
entender SEMÂNTICA de diff de código (se aquele trecho representa uma
escolha real, ou só a implementação direta de algo já decidido antes),
o que nenhum mecanismo baseado em regex/caminho consegue inferir de
forma confiável em geral. Distinguir as duas coisas é julgamento, não
fato observável -- a mesma categoria dos outros dois limites já
reconhecidos em `concept.md` (provar entendimento genuíno; confirmar
teste de preview).

Alternativas reais consideradas:

- **Inferir "escolha real" a partir do tamanho ou forma do diff** (ex.:
  mudança grande, ou que adiciona `if`/`else` novo) -- descartada:
  qualquer heurística desse tipo erra sistematicamente nos dois
  sentidos (refatoração grande sem escolha real nenhuma; escolha real
  pequena, uma linha) -- pior que não ter mecanismo nenhum, porque
  passaria a sensação de cobertura que não existe.
- **Não fazer nada, deixar só como limite reconhecido em prosa** --
  descartada parcialmente: resolve a honestidade sobre o limite, mas
  desperdiça a parte que DÁ pra mecanizar sem inferir semântica --
  garantir que a pergunta certa sempre aparece quando código muda,
  independente de documento ter sido tocado junto.
- **Portão de julgamento por contagem (peça 7, segunda forma,
  `gatilho-contagem=`) sobre o template de caminho do código do
  módulo** -- adotada: já existe, sem precisar de peça nova; dispara
  sempre que `minimo=` arquivos de código do escopo entram no commit,
  pergunta explicitamente se alguma escolha real aconteceu, devolve a
  resposta pra quem conduz a sessão, nunca decide sozinho.

## Decisão

Recomendação documentada em `COMO-USAR.md` (peça 7): projeto
hospedeiro que queira fechar essa lacuna o máximo possível declara um
`portao:` com `gatilho-contagem=` sobre o template de caminho do
código (não de documento) do módulo, `minimo=1`, perguntando algo como
"alguma escolha real entre alternativas aconteceu nesta mudança de
código? se sim, existe decisão registrada cobrindo?". Isso cobre
exatamente o buraco relatado (código muda sozinho, pergunta nunca
dispara) sem o módulo tentar adivinhar a resposta. Quarto ponto
acrescentado em `concept.md`, Limites reconhecidos: a mitigação
garante que a PERGUNTA sempre acontece quando código muda; quem
responde "foi escolha real, e tem decisão cobrindo" continua sendo
sempre humano -- o mecanismo nunca infere isso sozinho a partir do
diff.

## Consequências

- Nenhuma mudança de código nesta ADR -- `gatilho-contagem=` já existe
  desde a peça 7 original (decisions/0046/0050-adjacente, parte das
  sete peças de 19-12-2026); esta ADR é sobre COMO usá-la pra esse fim
  específico, documentado, e sobre reconhecer por escrito o que ela
  não resolve.
- Projeto hospedeiro sem essa declaração específica: continua exatamente
  como estava -- escolha real tomada só em código, sem documento
  tocado, não aciona pergunta nenhuma. Isso não é regressão desta ADR,
  é o limite que já existia, agora nomeado e com mitigação recomendada
  em vez de silencioso.
- `tasks.md`: pendência movida pra "Resolvidas", apontando pra esta
  ADR -- resolvida no sentido de "mitigada ao máximo mecanicamente
  possível, com o limite reconhecido por escrito", mesma categoria dos
  outros dois limites já aceitos nesses termos em `concept.md`.
