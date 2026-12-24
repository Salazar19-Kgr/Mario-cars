#!/usr/bin/env bash
# Prepara el entorno para administrar el proyecto (Termux o Linux).
set -euo pipefail
cd "$(dirname "$0")"
if [ -n "${TERMUX_VERSION:-}" ]; then
  echo "Termux detectado. Instalando git, gh, zip, unzip y python..."
  pkg update -y
  pkg install -y git gh zip unzip python
fi
missing=0
for tool in git gh zip unzip python3; do
  if command -v "$tool" >/dev/null 2>&1; then echo "OK    $tool"; else echo "FALTA $tool"; missing=1; fi
done
[ "$missing" -eq 0 ] || { echo "ERROR: instala las herramientas marcadas como FALTA y repite." >&2; exit 1; }
[ -f .env ] || cp .env.example .env
echo "Entorno listo. Siguiente paso: ./tools/validate.sh"
