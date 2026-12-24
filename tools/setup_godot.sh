#!/usr/bin/env bash
# Descarga Godot y sus plantillas de exportación (Linux x86_64 / GitHub Actions).
set -euo pipefail
V="${GODOT_VERSION:-4.4.1}"
BASE="https://github.com/godotengine/godot/releases/download/${V}-stable"
DEST="${1:-$HOME/godot}"
TPL="$HOME/.local/share/godot/export_templates/${V}.stable"
mkdir -p "$DEST" "$TPL"
curl -fsSL "$BASE/Godot_v${V}-stable_linux.x86_64.zip" -o "$DEST/godot.zip"
unzip -oq "$DEST/godot.zip" -d "$DEST"
mv "$DEST/Godot_v${V}-stable_linux.x86_64" "$DEST/godot"
curl -fsSL "$BASE/Godot_v${V}-stable_export_templates.tpz" -o "$DEST/templates.tpz"
unzip -oq -j "$DEST/templates.tpz" -d "$TPL"
rm "$DEST/godot.zip" "$DEST/templates.tpz"
echo "Godot listo en $DEST/godot"
