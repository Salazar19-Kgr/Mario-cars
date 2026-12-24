#!/usr/bin/env bash
# Crea un ZIP limpio con los archivos versionados en Git.
set -euo pipefail
cd "$(dirname "$0")/.."
git archive --format=zip --prefix=KRYTON-KART-RACING/ -o "${1:-../KRYTON-KART-RACING.zip}" HEAD
echo "ZIP creado: ${1:-../KRYTON-KART-RACING.zip}"
