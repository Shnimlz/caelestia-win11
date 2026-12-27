#!/usr/bin/env bash
# Abre una de las aplicaciones de estos dots en su propio proceso: abre.sh <fotos|notas> [archivo…]
raiz=$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)
app=${1:?}; shift
[[ $app =~ ^(fotos|notas)$ ]] || exit 2
export QML_IMPORT_PATH="$raiz/qml"
(($#)) || set -- ""
for f in "$@"; do
    [[ $f == file://* ]] && f=$(python3 -c 'import sys,urllib.parse as u; print(u.unquote(u.urlparse(sys.argv[1]).path))' "$f")
    CAELESTIA_ABRIR=${f:+$(realpath -m -- "$f")} setsid -f qs -p "$raiz/$app.qml" >/dev/null 2>&1
done
