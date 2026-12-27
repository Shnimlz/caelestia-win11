#!/usr/bin/env bash
# Escribe version.json: qué versión de los dots es esta. La versión es la fecha del commit y su orden.
cd "$(dirname "$0")/.." || exit 1
if commit=$(git rev-parse HEAD 2>/dev/null); then
    fecha=$(git show -s --format=%ct HEAD)
    version="$(date -u -d "@$fecha" +%Y.%m.%d).$(git rev-list --count HEAD)"
else
    commit="" fecha=0 version="sin versión"
fi
jq -n --arg v "$version" --arg c "$commit" --argjson f "$fecha" --arg r "${GITHUB_REPOSITORY:-Shnimlz/caelestia-win11}" --arg s "$(cat pruebas/shell.txt)" \
    '{version:$v,commit:$c,fecha:$f,repo:$r,shell:$s}'
