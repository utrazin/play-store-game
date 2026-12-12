#!/usr/bin/env bash
# Roda o modo de captura numa tela virtual de LARGxALT e guarda prints e log em PASTA.
# Uso: bash tools/ci/captura.sh 1080x1920 build/prints/celular
# Sai com erro se algum texto vazou da caixa, saiu da tela ou ficou por cima de outro,
# ou se apareceu erro de script.
set -uo pipefail
RES="$1"
PASTA="$(realpath -m "$2")"
LARG="${RES%x*}"
ALT="${RES#*x}"
mkdir -p "$PASTA"
timeout 600 xvfb-run -a -s "-screen 0 ${LARG}x${ALT}x24" \
  godot --path . --rendering-driver opengl3 --resolution "${LARG}x${ALT}" -- --captura="$PASTA" \
  > "$PASTA/captura.log" 2>&1
falhou=0
if grep -E "SCRIPT ERROR|Parse Error|Failed to load script" "$PASTA/captura.log"; then
  echo "::error::Erro de script na captura ${RES}"; falhou=1
fi
if grep -q "TEXTO VAZANDO" "$PASTA/captura.log"; then
  grep "TEXTO VAZANDO" "$PASTA/captura.log"
  echo "::error::Texto vazando na tela ${RES} ($(grep -c 'TEXTO VAZANDO' "$PASTA/captura.log") casos)"; falhou=1
fi
if ! grep -q "captura: textos vazando = " "$PASTA/captura.log"; then
  echo "::error::A captura ${RES} não chegou ao fim"; falhou=1
fi
exit "$falhou"
