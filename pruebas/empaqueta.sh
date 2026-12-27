#!/usr/bin/env bash
# Prepara lo que se publica: los dots en un .tar.gz con su suma, los paquetes de idioma y las novedades.
#   pruebas/empaqueta.sh <carpeta>
set -euo pipefail
cd "$(dirname "$0")/.."
sale=$(realpath -m "${1:?falta la carpeta}"); mkdir -p "$sale"
pruebas/version.sh >"$sale/version.json"
n=caelestia-win11
t=$(mktemp -d)
# Sin los vídeos: pesan más que todo lo demás y no se instalan
git archive --prefix=$n/ HEAD -- . ':!media' ':!.github' | tar -x -C "$t"
cp "$sale/version.json" "$t/$n/"
# La versión de cada idioma sube sola cuando cambia su archivo
for f in idiomas/*.json; do
    v=$(git log -1 --format=%cd --date=format:%Y.%m.%d -- "$f").$(git rev-list --count HEAD -- "$f")
    jq --indent 1 --arg v "$v" '.version=$v' "$f" >"$t/$n/$f"
    cp "$t/$n/$f" "$sale/idioma-$(basename "$f")"
done
tar -C "$t" --sort=name --owner=0 --group=0 --mtime="@$(jq .fecha "$sale/version.json")" -cf - $n | gzip -9n >"$sale/$n.tar.gz"
(cd "$sale" && sha256sum $n.tar.gz >$n.tar.gz.sha256)
python3 -I "$t/$n/pruebas/idiomas.py" indice >"$sale/idiomas.json"
cp local/bin/$n "$sale/"
antes=$(git describe --tags --abbrev=0 2>/dev/null || true)
{
    git log --no-merges --format='- %s%n%w(0,2,2)%b' ${antes:+"$antes..HEAD"} -n 30 | grep -viE '^\s*(co-authored-by|signed-off-by|claude-session):' | cat -s
    printf '\nHechos para el shell `%s`. Se instalan desde **Configuración > Linux Update**.\n' "$(cat pruebas/shell.txt)"
} >"$sale/notas.md"
ls -la "$sale"
