#!/usr/bin/env bash
# Valida o projeto com o Godot headless. Sai com erro se algo falhar.
# 1) importa o projeto; 2) roda tests/run_tests.gd; 3) abre a cena principal
# por alguns quadros e falha se aparecer erro de script; 4) validador Python dos dados.
set -uo pipefail
falhou=0
LOG_DIR="build/logs"
mkdir -p "$LOG_DIR"

tem_erro() {
  grep -E "SCRIPT ERROR|Parse Error|Failed to load script|ERROR:" "$1"
}

echo "::group::Importar o projeto"
godot --headless --path . --import 2>&1 | tee "$LOG_DIR/importar.log"
if tem_erro "$LOG_DIR/importar.log"; then
  echo "::error::Erros na importação (veja acima)"; falhou=1
fi
echo "::endgroup::"

echo "::group::Testes (tests/run_tests.gd)"
godot --headless --path . -s res://tests/run_tests.gd 2>&1 | tee "$LOG_DIR/testes.log"
status=${PIPESTATUS[0]}
if [[ $status -ne 0 ]] || ! grep -q "OK: todos os testes passaram" "$LOG_DIR/testes.log" || tem_erro "$LOG_DIR/testes.log"; then
  echo "::error::Os testes do Godot falharam (código $status)"; falhou=1
fi
echo "::endgroup::"

echo "::group::Abrir a cena principal (fumaça)"
godot --headless --path . --quit-after 120 2>&1 | tee "$LOG_DIR/cena.log"
if tem_erro "$LOG_DIR/cena.log"; then
  echo "::error::A cena principal mostrou erros (veja acima)"; falhou=1
fi
echo "::endgroup::"

echo "::group::Validador dos dados (Python)"
if ! python3 tools/validar_dados.py; then
  echo "::error::O validador dos dados falhou"; falhou=1
fi
echo "::endgroup::"

exit "$falhou"
