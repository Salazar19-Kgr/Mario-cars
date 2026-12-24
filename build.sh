#!/usr/bin/env bash
# Uso: ./build.sh [test|windows|android|nube]
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-nube}"
die() { echo "ERROR: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "Falta '$1'. $2"; }

local_godot() {
  need "${GODOT:-godot}" "Instala Godot 4.4.1 o define GODOT=/ruta/godot. En Termux usa: ./build.sh nube"
  "${GODOT:-godot}" --headless --path game --import
}

case "$MODE" in
  test)
    local_godot
    "${GODOT:-godot}" --headless --path game -s res://tests/run_tests.gd ;;
  windows)
    local_godot
    mkdir -p builds/windows
    "${GODOT:-godot}" --headless --path game --export-release Windows
    need makensis "Instala NSIS para crear el instalador."
    makensis -V2 installer/windows.nsi ;;
  android)
    [ -n "${ANDROID_HOME:-}" ] || die "Define ANDROID_HOME con la ruta del Android SDK (ver documentation/COMPILACION.md)."
    local_godot
    mkdir -p builds/android
    "${GODOT:-godot}" --headless --path game --export-debug Android ;;
  nube)
    need gh "En Termux: pkg install gh  y luego: gh auth login"
    gh workflow run build.yml
    echo "Compilación lanzada. Míralo con: gh run watch" ;;
  *) die "Modo desconocido: $MODE (test|windows|android|nube)" ;;
esac
