#!/usr/bin/env bash
# Instala o Godot headless e (opcional) os export templates no runner do GitHub Actions.
# Usa os releases oficiais no GitHub. Variáveis: VERSAO (ex. 4.7.2), TEMPLATES (true/false).
set -euo pipefail

TAG="${VERSAO}-stable"
BIN_DIR="$HOME/godot-bin"
BIN="$BIN_DIR/godot"
TPL_DIR="$HOME/.local/share/godot/export_templates/${VERSAO}.stable"

baixar() {
  # Tenta o repositório principal e, se falhar, o godot-builds (os dois são oficiais).
  local arquivo="$1" destino="$2"
  for repo in godotengine/godot godotengine/godot-builds; do
    if curl -fsSL --retry 3 -o "$destino" "https://github.com/${repo}/releases/download/${TAG}/${arquivo}"; then
      return 0
    fi
  done
  echo "::error::Não consegui baixar ${arquivo} do release ${TAG}"
  return 1
}

if [[ ! -x "$BIN" ]]; then
  mkdir -p "$BIN_DIR"
  baixar "Godot_v${TAG}_linux.x86_64.zip" /tmp/godot.zip
  unzip -q -o /tmp/godot.zip -d /tmp/godot
  mv "/tmp/godot/Godot_v${TAG}_linux.x86_64" "$BIN"
  chmod +x "$BIN"
fi
echo "$BIN_DIR" >> "$GITHUB_PATH"
"$BIN" --headless --version

if [[ "${TEMPLATES:-false}" == "true" && ! -f "$TPL_DIR/version.txt" ]]; then
  baixar "Godot_v${TAG}_export_templates.tpz" /tmp/templates.tpz
  mkdir -p "$TPL_DIR"
  unzip -q -o /tmp/templates.tpz -d /tmp/tpl
  mv /tmp/tpl/templates/* "$TPL_DIR/"
  rm -f /tmp/templates.tpz
  ls "$TPL_DIR"
fi
