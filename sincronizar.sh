#!/usr/bin/env bash
# Trae al repo la configuración actual del equipo, según archivos.txt. No sube nada.
# Los enlaces del shell al paquete no se guardan: los rehace instalar.sh.
set -euo pipefail
repo=$(cd "$(dirname "$0")" && pwd)
origen=${1:-$HOME}

destino() { # .config/x -> config/x, .local/x -> local/x
    printf '%s/%s' "$repo" "${1#.}"
}

rm -rf -- "$repo/config" "$repo/local"
while IFS= read -r ruta; do
    [[ -z $ruta || $ruta == \#* ]] && continue
    [[ -e $origen/$ruta ]] || { echo "no está: $ruta"; continue; }
    d=$(destino "$ruta")
    mkdir -p "$(dirname "$d")"
    if [[ -d $origen/$ruta ]]; then
        rsync -a --info=nonreg0 --no-links --prune-empty-dirs --exclude '*.bak' --exclude '*.anterior' --exclude 'current.*' "$origen/$ruta/" "$d/"
    else
        cp -L -- "$origen/$ruta" "$d"
    fi
done <"$repo/archivos.txt"

# Rutas del usuario → $HOME, para que sirva en cualquier cuenta
grep -rIlF "$HOME" "$repo/config" "$repo/local" 2>/dev/null | while IFS= read -r f; do
    sed -i "s#$HOME#\$HOME#g" "$f"
done

if command -v pacman >/dev/null; then
    mkdir -p "$repo/paquetes"
    pacman -Qqen >"$repo/paquetes/repos.txt"
    pacman -Qqem >"$repo/paquetes/aur.txt"
    command -v flatpak >/dev/null && flatpak list --app --columns=application >"$repo/paquetes/flatpak.txt"
fi
[[ -r /etc/gamemode.ini ]] && mkdir -p "$repo/sistema" && cp /etc/gamemode.ini "$repo/sistema/"

"$repo/revisar.sh"
