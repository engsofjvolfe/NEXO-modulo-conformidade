#!/bin/bash
# stop_auditor_final_check.sh -- evento: Stop
#
# Antes deste script existir, a auditoria final era um gancho do tipo
# "agent" nativo do Claude Code -- achado ao vivo, confirmado pelo
# usuário, com erro real colado na conversa ("Read tool denied",
# "Bash commands also blocked"): esse tipo de gancho perde acesso a
# ferramenta quando a sessão principal está no modo automático, porque
# ele dispara uma SUB-SESSÃO separada, sem o mesmo acesso. Esta
# checagem nunca inventa outro mecanismo pra isso -- reaproveita
# exatamente o padrão já usado e confirmado pro /revisar-pr
# (pr-review-log.txt vs. edit-order.log, dispatch_pretooluse.sh, seção
# "revisão e descrição de PR"): um registro, com timestamp, escrito só
# pelo SUBAGENTE de verdade (ferramenta Agent comum -- nunca gancho
# nativo), comparado contra a última edição da sessão. Sem prova
# fresca, bloqueia e instrui a chamar o subagente "auditor-final" --
# ele é quem lê o transcript inteiro (com Read em offset/limit, se for
# grande, nunca "ler tudo de uma vez só"), relê o arquivo de instruções
# do projeto do zero, e grava a prova como último passo da própria
# instrução dele. Fato mecânico, sem IA nenhuma aqui dentro -- quem
# julga é sempre o subagente, com acesso a ferramenta de verdade.

source "$(dirname "$0")/lib/common.sh"
source "$(dirname "$0")/lib/convencao.sh"
read_input

if is_authorized; then
  log_override "stop_auditor_final_check" "$(authorized_reason)"
  exit 0
fi

# Sem nenhuma edição real nesta sessão, não há o que auditar -- resposta
# puramente conversacional nunca precisa de auditoria final.
[[ -s "$EDIT_LOG" ]] || exit 0
LAST_EDIT=$(tail -n 1 "$EDIT_LOG" | awk '{print $1}')
[[ -z "$LAST_EDIT" ]] && exit 0

if question_already_asked "auditor-final"; then
  exit 0
fi

LAST_AUDIT=""
[[ -s "$AUDITOR_FINAL_LOG" ]] && LAST_AUDIT=$(tail -n 1 "$AUDITOR_FINAL_LOG" | awk '{print $1}')

if [[ -z "$LAST_AUDIT" || "$LAST_AUDIT" < "$LAST_EDIT" ]]; then
  mark_question_asked "auditor-final" "auditoria final pendente ou desatualizada"
  block "auditoria final" "nenhuma auditoria final de verdade, mais nova que a última edição desta sessão, registrada em $AUDITOR_FINAL_LOG. Chame agora o subagente 'auditor-final' (ferramenta Agent) -- ele relê o arquivo de instruções do projeto do zero, confere cada regra contra o estado real, e grava a prova sozinho ao terminar. Só tente encerrar a resposta depois disso. Se não houver nada de fato a auditar, use AUTORIZO-TRAVA: <motivo>."
fi

exit 0
