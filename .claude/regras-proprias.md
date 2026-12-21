# Regras próprias deste repositório (módulo de conformidade)

Declaração das regras do próprio repositório do módulo, lida pelos
mesmos ganchos que ele oferece a qualquer projeto -- o módulo usa nele
mesmo o que fornece. Origem de cada regra: [CONTRIBUINDO.md](../CONTRIBUINDO.md)
e [CONVENCOES.md](../CONVENCOES.md).

<!-- conformidade-branches-protegidas-inicio -->
branch-protegida: main
<!-- conformidade-branches-protegidas-fim -->

<!-- conformidade-padroes-inicio -->
padrao: sem-emoji tipo=proibido valor=@emoji superficie=edicao,commit-mensagem,commit-diff,resposta absoluto=sim motivo="nunca emoji, nem na mensagem nem em nenhum arquivo do commit (CONTRIBUINDO.md)."
padrao: sem-coautor tipo=proibido valor="Co-Authored-By" superficie=commit-mensagem ignorar-maiusculas=sim absoluto=sim motivo="a mensagem de commit nunca leva a linha 'Co-Authored-By' (CONTRIBUINDO.md)."
padrao: commit-sem-narrativa tipo=proibido valor="descobrimos que|depois de tentar .* percebemos que|a causa acabou sendo" superficie=commit-mensagem ignorar-maiusculas=sim absoluto=sim motivo="commit descreve o fato final, nunca a jornada de investigação (CONTRIBUINDO.md)."
padrao: titulo-sem-prefixo tipo=proibido valor="^(docs|fix|feat|chore|refactor|style|test)(\(.+\))?:" superficie=commit-titulo
padrao: corpo-em-lista tipo=proibido valor="^[^-*[:space:]]" superficie=commit-corpo-linha ate="^[Tt][Ee][Ss][Tt][Aa][Dd][Oo]"
<!-- conformidade-padroes-fim -->
