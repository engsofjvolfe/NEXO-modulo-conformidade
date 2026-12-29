#!/bin/bash
# mensagem-da-pessoa.sh -- momento: a pessoa mandou uma mensagem
# (roda antes de a IA processar a mensagem, em toda mensagem, sem
# exceção).
#
# Bilhetes possíveis, cada um consultado pelos outros ganchos desta
# mesma resposta -- em vez de cada um vasculhar a conversa inteira à
# procura da frase por conta própria (impreciso, podia pegar uma
# autorização de mensagens atrás por engano): "AUTORIZO-TRAVA:" (libera
# só a última trava liberável que barrou uma ação da sessão principal,
# só naquela ação, uma vez -- decisions/0073), a frase de cada portão declarado (peça 7, só
# aquele portão), a frase de sobrescrever branch protegida (peça 8), e
# a marca de "pergunta já feita" (ver mais abaixo). Autorização geral
# rejeita o caso em que o texto depois de "AUTORIZO-TRAVA:" é só o
# placeholder do exemplo ("<motivo>", sem nada real escrito) -- ver
# comentário mais abaixo.
#
# Todo bilhete é apagado a cada mensagem nova sem a frase
# correspondente -- uma autorização nunca fica "pendurada"; a de
# AUTORIZO-TRAVA ainda se gasta quando a ação liberada passa. O texto de confirmação sai
# como aviso (saida_aviso "mensagem-da-pessoa", lib/common.sh).

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

# Numa sessão de assistente do módulo (assistente_do_modulo, lib/common.sh
# -- o juiz chamado pelo vigia do git, por exemplo), a mensagem que chega
# é a chamada do módulo, com os dados de uma ação: nunca é da pessoa.
# Nenhuma frase vale ali, e nada é registrado nem apagado -- uma mensagem
# de commit com uma frase, entregue ao juiz, nunca vira liberação.
[[ -n "$(assistente_do_modulo)" ]] && exit 0

PROMPT=$(entrada mensagem-da-pessoa)

# Mensagem da pessoa chegou: o bloqueio sem resposta, se havia, teve
# resposta (decisions/0074).
[[ -n "$BLOQUEIO_SEM_RESPOSTA_FILE" ]] && : > "$BLOQUEIO_SEM_RESPOSTA_FILE"

# Achado ao vivo nesta rodada: uma mensagem que só CITA a frase
# "AUTORIZO-TRAVA: <motivo>." -- por exemplo, colando o texto de um
# gancho de bloqueio, que usa esse padrão como exemplo de como usar a
# autorização -- batia neste grep e liberava a sessão inteira sem
# nenhuma decisão real da pessoa. Antes de aceitar, exige que o texto
# depois de "AUTORIZO-TRAVA:" NÃO COMECE com o placeholder literal
# "<motivo>" -- placeholder no início nunca é autorização de verdade,
# é o padrão do exemplo reaparecendo, mesmo com mais texto depois (ex.:
# ". valeu", ou o resto do gancho colado). Uma autorização legítima
# nunca começa dessa forma. Achado a mais, na mesma rodada: a primeira
# versão desta correção exigia que o texto inteiro fosse só
# "<motivo>" (com `$` no fim do padrão) -- não bastava, porque o texto
# capturado quase sempre tem algo depois (o resto da frase onde o
# exemplo apareceu colado). Corrigido pra checar só o início.
if echo "$PROMPT" | grep -q "AUTORIZO-TRAVA:"; then
  MOTIVO=$(echo "$PROMPT" | grep -o "AUTORIZO-TRAVA:.\{1,300\}" | head -n 1)
  RAZAO_LIMPA=$(echo "$MOTIVO" | sed -E 's/^AUTORIZO-TRAVA:[[:space:]]*//')
  # Segundo achado, na mesma família de problema (a mensagem só CITA a
  # frase, sem intenção real de autorizar agora): o placeholder
  # "<motivo>" não é o único jeito de citar a frase sem querer usá-la
  # de verdade -- uma mensagem contando o que aconteceu numa sessão
  # anterior ("...só desbloqueou quando você escreveu AUTORIZO-TRAVA:
  # ....") também batia no grep acima, com um "motivo" que não é
  # motivo nenhum (só reticências, "...."), seguido do resto da frase
  # da pessoa contando a história ("Isso sugere que..."). Reproduzido
  # ao vivo nesta rodada. Uma primeira tentativa de correção (exigir 4
  # letras em qualquer lugar do texto capturado) não bastou -- o resto
  # da frase, contando a história, quase sempre tem letras de sobra,
  # então quase nunca rejeitava nada; testado isoladamente, confirmado
  # que passava batido. Corrigido pra checar só o início, mesmo
  # princípio já usado pro placeholder: reticências (duas ou mais
  # reticências, "..") logo no começo do texto, antes de qualquer
  # letra, também nunca é motivo real -- é o mesmo padrão de "citação
  # sem conteúdo" do placeholder, só com pontuação diferente.
  if echo "$RAZAO_LIMPA" | grep -qiE '^<[[:space:]]*motivo[[:space:]]*>' || echo "$RAZAO_LIMPA" | grep -qE '^\.{2,}'; then
    : > "$AUTH_FILE"
    log_override "mensagem-da-pessoa" "IGNORADO -- sem motivo real escrito: $MOTIVO"
  elif [[ ! -s "$TRAVA_PENDENTE_FILE" ]]; then
    : > "$AUTH_FILE"
    log_override "mensagem-da-pessoa" "IGNORADO -- nenhuma trava pendente: $MOTIVO"
    saida_aviso "mensagem-da-pessoa" "Nenhuma trava liberável barrou ação nesta sessão desde a sua última mensagem: nada foi liberado."
  else
    IFS=$'\t' read -r TRAVA_P ALVO_P TEXTO_P < "$TRAVA_PENDENTE_FILE"
    # Outra ação: começa do zero. Mesma ação: soma (a trava seguinte que
    # a mesma ação encontrou).
    if [[ -s "$AUTH_FILE" ]] && awk -F'\t' -v a="$ALVO_P" '$2 != a { f = 1 } END { exit !f }' "$AUTH_FILE"; then
      : > "$AUTH_FILE"
    fi
    printf '%s\t%s\t%s\n' "$TRAVA_P" "$ALVO_P" "$(printf '%s' "$RAZAO_LIMPA" | tr '\t\n' '  ')" >> "$AUTH_FILE"
    : > "$TRAVA_PENDENTE_FILE"
    log_override "mensagem-da-pessoa" "$TRAVA_P -- $MOTIVO"
    TRAVA_CURTA=$(trava_texto_curto "$TRAVA_P")
    saida_aviso "mensagem-da-pessoa" "Liberada só a trava '$TRAVA_CURTA', só pra esta ação, uma vez: $TEXTO_P. Motivo: $RAZAO_LIMPA"
  fi
else
  : > "$AUTH_FILE"
  : > "$TRAVA_PENDENTE_FILE"
fi

# Exceção própria, separada de AUTORIZO-TRAVA de propósito --
# antes-da-acao.sh, seção 3b (antigo pre_git_rules.sh), pontos 1
# e 1b (reescrever histórico ou commitar direto numa branch protegida,
# peça 8 de lib/convencao.sh) nunca aceitam AUTORIZO-TRAVA: é a ação
# mais difícil de desfazer deste projeto (reescrever/commitar direto
# em branch compartilhada), grave demais pra destravar com a mesma
# frase genérica usada o tempo todo pra heurística de rotina. Frase
# própria, mais longa, mesma proteção contra abuso já usada em
# AUTORIZO-TRAVA (placeholder "<motivo>" ou reticências sem conteúdo
# real no início não contam). Escreve numa confirmação pontual
# (CONFIRM_DIR), nunca no AUTH_FILE geral -- destrava só esses dois
# pontos específicos, nada mais do resto dos ganchos. Frase em si não
# cita nome de branch nenhum (nunca "develop"/"main") -- o nome real,
# declarado no arquivo de instruções, só aparece na mensagem de
# bloqueio, nunca na frase que destrava.
# Frase padrao do modulo, mais qualquer outra que o projeto hospedeiro
# declarar (peca 8, frase-sobrescrever:) -- nenhuma frase de projeto
# escrita aqui.
FRASES_DM="AUTORIZO-SOBRESCREVER-BRANCH-PROTEGIDA"
while IFS= read -r FRASE_EXTRA; do
  [[ -z "$FRASE_EXTRA" ]] && continue
  FRASES_DM="${FRASES_DM}|$(printf '%s' "$FRASE_EXTRA" | sed -E 's/[][\\.^$*+?(){}|/]/\\&/g')"
done < <(frases_sobrescrever_declaradas)
FRASE_DM="(${FRASES_DM}):"
# Mensagem nova: o commit direto anotado na mensagem anterior
# (commit_direto_liberar, peça 8) deixa de valer pro vigia do git -- a
# frase desta mensagem, se houver, libera a próxima tentativa da IA.
: > "${SESSION_STATE_DIR}/${LIBERACAO_COMMIT_DIRETO}" 2>/dev/null
if echo "$PROMPT" | grep -Eq "$FRASE_DM"; then
  MOTIVO_DM=$(echo "$PROMPT" | grep -Eo "${FRASE_DM}.{1,300}" | head -n 1)
  RAZAO_DM=$(echo "$MOTIVO_DM" | sed -E "s/^${FRASE_DM}[[:space:]]*//")
  if echo "$RAZAO_DM" | grep -qiE '^<[[:space:]]*motivo[[:space:]]*>' || echo "$RAZAO_DM" | grep -qE '^\.{2,}'; then
    : > "${CONFIRM_DIR}/${CONFIRMACAO_SOBRESCREVER_PROTEGIDA}"
    log_override "mensagem-da-pessoa" "IGNORADO -- sem motivo real escrito (sobrescrever branch protegida): $MOTIVO_DM"
  else
    echo "$MOTIVO_DM" > "${CONFIRM_DIR}/${CONFIRMACAO_SOBRESCREVER_PROTEGIDA}"
    log_override "mensagem-da-pessoa" "SOBRESCREVER BRANCH PROTEGIDA: $MOTIVO_DM"
    saida_aviso "mensagem-da-pessoa" "Autorização registrada para ESTA mensagem (reescrever histórico ou commitar direto em branch protegida): $MOTIVO_DM"
  fi
else
  : > "${CONFIRM_DIR}/${CONFIRMACAO_SOBRESCREVER_PROTEGIDA}"
fi

# Confirmação pontual pra cada ponto de checagem que só um humano pode
# resolver (nunca eu sozinho, nunca a resposta anterior de outra
# sessão) -- mais estreita que AUTORIZO-TRAVA (resolve só aquele ponto
# específico, nunca libera o resto do gancho). Fonte dos pares não é
# mais uma tabela fixa escrita à mão aqui dentro -- vem de
# portoes_frases_declaradas (peça 7, lib/convencao.sh), que lê cada
# "portao:" declarado no arquivo de instruções do projeto hospedeiro
# (pergunta/confirmacao livres, escolhidas pelo projeto, nunca por
# este módulo). Consequência direta e obrigatória de peça 7: sem esta
# troca, nenhuma frase de confirmação declarada por um projeto
# hospedeiro jamais teria onde ser gravada. Mesmo corpo de laço de
# antes, mesma regra de não ficar "pendurada": todo arquivo listado é
# limpo a cada mensagem nova, escrito só quando a frase exata aparece
# NESTA mensagem sua.
#
# Achado ao vivo (rodada anterior): a vírgula literal, dentro de uma
# frase exigida (ex.: "commit revisado, confirmado"), é fácil de
# esquecer ao digitar de cabeça -- uma tentativa real, faltando só essa
# vírgula, não batia com a comparação exata (grep -qi de string
# literal) e não destravava nada, sem nenhum aviso de "quase bateu,
# faltou a vírgula". Corrigido, e preservado aqui: a vírgula de cada
# frase vira opcional na comparação (`,?` numa expressão regular, no
# lugar da string literal) -- continua exigindo o resto das palavras,
# na ordem, só a pontuação entre elas fica tolerante.
while IFS= read -r par; do
  [[ -z "$par" ]] && continue
  frase="${par%%|*}"
  nome="${par##*|}"
  arquivo="${CONFIRM_DIR}/${nome}"
  frase_regex=$(echo "$frase" | sed -E 's/, /,? */g')
  if echo "$PROMPT" | grep -qiE "$frase_regex"; then
    echo "confirmado" > "$arquivo"
    log_override "mensagem-da-pessoa" "$frase"
  else
    : > "$arquivo"
  fi
done < <(portoes_frases_declaradas)

# Toda marca de "já perguntei isso, esperando resposta" (ver
# question_already_asked/mark_question_asked, lib/common.sh) é apagada
# aqui -- mensagem nova de verdade chegou, então faz sentido perguntar
# de novo se a situação ainda pedir. Sem isso, um bloqueio do evento
# Stop cuja resposta só a pessoa conduzindo a sessão sabe nunca
# deixaria a resposta terminar de verdade enquanto ela não respondesse
# -- cada tentativa de terminar dispara o mesmo bloqueio de novo, sem
# nenhuma mensagem nova no meio, me obrigando a continuar escrevendo
# mesmo sem nada novo pra dizer.
rm -f "${PENDING_QUESTION_DIR:?}"/* 2>/dev/null

exit 0
