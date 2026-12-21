#!/bin/bash
# Liga este módulo a um projeto hospedeiro -- rodar UMA vez, de dentro
# da RAIZ do projeto hospedeiro, apontando pro script na pasta do
# módulo, onde quer que ela esteja, e dizendo qual é o arquivo de
# declaração do projeto (relativo à raiz dele), por exemplo:
#   /caminho/do/modulo/scripts/instalar.sh docs/conformidade.md
#
# O projeto chama o módulo; nada do módulo é copiado pra dentro do
# projeto, e o módulo não conhece nem configura ferramenta de IA
# nenhuma (decisions/0066). Este script só escreve, na configuração do
# git do projeto:
#   - conformidade.declaracoes: o arquivo de declaração do projeto;
#   - core.hooksPath: os vigias nativos do git, na pasta do módulo.
# Ligar a ferramenta de IA do projeto aos ganchos é sempre o arquivo do
# próprio projeto que faz (ver COMO-USAR.md).

set -e

RAIZ_DIR="$(pwd)"
MODULO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DECLARACOES="$1"

if [[ "$RAIZ_DIR" == "$MODULO_DIR" || "$RAIZ_DIR" == "$MODULO_DIR"/* ]]; then
  echo "Erro: rode este comando da RAIZ do projeto hospedeiro, nunca de dentro" >&2
  echo "da pasta do módulo. Exemplo: /caminho/do/modulo/scripts/instalar.sh docs/conformidade.md" >&2
  exit 1
fi

if [[ -z "$DECLARACOES" ]]; then
  echo "Erro: diga qual é o arquivo de declaração do projeto, relativo à raiz dele." >&2
  echo "Exemplo: /caminho/do/modulo/scripts/instalar.sh docs/conformidade.md" >&2
  exit 1
fi

if [[ ! -f "${RAIZ_DIR}/${DECLARACOES}" && ! -f "$DECLARACOES" ]]; then
  echo "Aviso: '$DECLARACOES' ainda não existe -- crie o arquivo antes de usar os ganchos." >&2
fi

echo "Módulo: $MODULO_DIR"
echo "Projeto: $RAIZ_DIR"

git -C "$RAIZ_DIR" config conformidade.declaracoes "$DECLARACOES"
echo "  git conformidade.declaracoes -> $DECLARACOES"

git -C "$RAIZ_DIR" config core.hooksPath "${MODULO_DIR}/scripts/hooks"
echo "  git core.hooksPath -> ${MODULO_DIR}/scripts/hooks"

echo ""
echo "Ligue a ferramenta de IA do projeto aos ganchos em ${MODULO_DIR}/ganchos,"
echo "no arquivo do próprio projeto que a configura (ver COMO-USAR.md)."
