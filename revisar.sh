#!/usr/bin/env bash
# Busca claves, correos y direcciones antes de publicar. Sale con error si encuentra algo.
set -uo pipefail
cd "$(dirname "$0")" || exit 2
patrones='gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|xox[abprs]-[0-9A-Za-z-]+|-----BEGIN [A-Z ]*PRIVATE KEY|[Bb]earer [A-Za-z0-9._-]{20,}|(password|passwd|secret|token|api_?key)["'"'"' ]*[:=] *["'"'"'][^"'"'"' ]{8,}["'"'"']|[A-Za-z0-9._%+-]+@(gmail|hotmail|outlook|proton|icloud|yahoo)\.[a-z]+|([0-9a-f]{2}:){5}[0-9a-f]{2}'
if grep -rInE --exclude-dir=.git --exclude=revisar.sh "$patrones" .; then
    echo "Hay algo que parece privado. Quítalo antes de publicar." >&2
    exit 1
fi
echo "Revisión: no hay claves, correos ni direcciones físicas."
