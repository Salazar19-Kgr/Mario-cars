#!/usr/bin/env bash
# Comprobaciones que funcionan sin Godot (válidas en Termux).
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
for f in game/project.godot game/export_presets.cfg game/scenes/intro.tscn game/scenes/main_menu.tscn game/audio/intro.wav game/textures/icon.png .github/workflows/build.yml; do
  if [ -s "$f" ]; then echo "OK    $f"; else echo "FALTA $f"; fail=1; fi
done
if grep -rIlE 'sb_secret_[A-Za-z0-9]|eyJhbGciOi|BEGIN [A-Z ]*PRIVATE KEY' --exclude-dir=.git --exclude=validate.sh --exclude=.env . ; then
  echo "ERROR: posible secreto en los archivos listados."; fail=1
else
  echo "OK    sin claves privadas detectadas"
fi
exit $fail
