# Regras próprias deste repositório (módulo de conformidade)

Declaração das regras do próprio repositório do módulo, lida pelos
mesmos ganchos que ele oferece a qualquer projeto -- o módulo usa nele
mesmo o que fornece. Origem de cada regra: [CONTRIBUINDO.md](CONTRIBUINDO.md)
e [CONVENCOES.md](CONVENCOES.md). Ligado pela chave
`conformidade.declaracoes` da configuração do git deste repositório
(`scripts/instalar-hooks.sh regras-proprias.md`).

<!-- conformidade-branches-protegidas-inicio -->
branch-protegida: main
<!-- conformidade-branches-protegidas-fim -->

<!-- conformidade-padroes-inicio -->
padrao: sem-emoji tipo=proibido valor=@emoji superficie=edicao,commit-mensagem,commit-diff,resposta absoluto=sim motivo="nunca emoji, nem na mensagem nem em nenhum arquivo do commit (CONTRIBUINDO.md)."
padrao: sem-coautor tipo=proibido valor="Co-Authored-By" superficie=commit-mensagem ignorar-maiusculas=sim absoluto=sim motivo="a mensagem de commit nunca leva a linha 'Co-Authored-By' (CONTRIBUINDO.md)."
padrao: titulo-sem-prefixo tipo=proibido valor="^(docs|fix|feat|chore|refactor|style|test)(\(.+\))?:" superficie=commit-titulo
padrao: corpo-em-lista tipo=proibido valor="^[^-*[:space:]]" superficie=commit-corpo-linha ate="^[Tt][Ee][Ss][Tt][Aa][Dd][Oo]"
<!-- conformidade-padroes-fim -->

<!-- conformidade-julgamentos-inicio -->
julgamento: narra-processo momento=commit exceto-caminho="*analysis.md" pergunta="A mensagem ou os documentos do commit narram o processo em vez do fato final?"
julgamento: correcao-na-tarefa momento=commit contexto=tarefa pergunta="A mensagem ou os documentos do commit tratam como correção algo desta mesma tarefa?"
julgamento: versao-de-novo momento=commit contexto=tarefa pergunta="A versão sobe de novo num documento que esta tarefa já versionou?"
julgamento: tom-pessoal momento=commit exceto-caminho="*analysis.md,CONVENCOES.md" pergunta="Algum documento do commit usa tom pessoal?"
<!-- conformidade-julgamentos-fim -->
