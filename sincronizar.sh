#!/usr/bin/env bash
# Trae al repo la configuración actual del equipo, según archivos.txt. No sube nada.
# Los enlaces del shell al paquete no se guardan: los rehace instalar.sh.
#   ./sincronizar.sh [carpeta personal]   por defecto, la tuya
# Lo prepara todo aparte y solo cambia el repo si ha salido entero.
set -euo pipefail
repo=$(cd "$(dirname "$0")" && pwd)
origen=${1:-$HOME}
[[ -d $origen ]] || { echo "No existe la carpeta $origen. No se ha tocado nada." >&2; exit 1; }
origen=$(cd "$origen" && pwd)

# Lo mínimo para creer que es una carpeta personal con estos dots
for x in .config/caelestia/shell.json .config/quickshell/caelestia/shell.qml .config/hypr/hyprland.lua; do
    [[ -f $origen/$x ]] || { echo "En $origen no está $x, así que no parece la carpeta buena. No se ha tocado nada." >&2; exit 1; }
done
sin_guardar=$(git -C "$repo" status --porcelain -- config local equipo idiomas 2>/dev/null || true)
if [[ -n $sin_guardar && ${FORZAR:-} != 1 ]]; then
    echo "Hay cambios sin guardar en el repo y se perderían. Haz un commit, o repítelo con FORZAR=1:" >&2
    echo "$sin_guardar" >&2
    exit 1
fi

nuevo=$repo/.nuevo
[[ -e $nuevo ]] && { echo "Quedó $nuevo de una vez que se cortó. Míralo y quítalo antes de seguir." >&2; exit 1; }
mkdir -p "$nuevo"/{config,local,equipo}

# .config/x → config/x; con «equipo:» delante, equipo/config/x (hardware de esta máquina)
while IFS= read -r ruta; do
    [[ -z $ruta || $ruta == \#* ]] && continue
    base=$nuevo
    if [[ $ruta == equipo:* ]]; then base=$nuevo/equipo; ruta=${ruta#equipo:}; fi
    if [[ ! -e $origen/$ruta ]]; then echo "no está: $ruta"; continue; fi
    d="$base/${ruta#.}"
    mkdir -p "$(dirname "$d")"
    if [[ -d $origen/$ruta ]]; then
        rsync -a --info=nonreg0 --no-links --prune-empty-dirs --exclude '*.bak' --exclude '*.anterior' --exclude 'current.*' --exclude __pycache__ "$origen/$ruta/" "$d/"
    else
        cp -L -- "$origen/$ruta" "$d"
    fi
    # Lo de «equipo» que venía dentro de una carpeta general no se repite
    if [[ $base == */equipo && -e $nuevo/${ruta#.} ]]; then rm -r -- "${nuevo:?}/${ruta#.}"; fi
done <"$repo/archivos.txt"

# Rutas del usuario → $HOME, para que sirva en cualquier cuenta
grep -rIlF "$HOME" "$nuevo" 2>/dev/null | while IFS= read -r f; do sed -i "s#$HOME#\$HOME#g" "$f"; done

# Ajustes del shell que solo valen aquí: el fondo lo pone Waywallen, y el idioma y el explorador son los míos
jq --indent 4 '.background.wallpaperEnabled=true | .general.language="" | .general.apps.explorer=["xdg-open","$HOME"]' "$nuevo/config/caelestia/shell.json" >"$nuevo/shell.json"
mv "$nuevo/shell.json" "$nuevo/config/caelestia/shell.json"

for x in config local equipo; do
    mkdir -p "$repo/$x"
    rsync -a --delete "$nuevo/$x/" "$repo/$x/"
done
find "$nuevo" -depth -delete

if command -v pacman >/dev/null && [[ $origen == "$HOME" ]]; then
    mkdir -p "$repo/paquetes"
    pacman -Qqen >"$repo/paquetes/repos.txt"
    pacman -Qqem >"$repo/paquetes/aur.txt"
    command -v flatpak >/dev/null && flatpak list --app --columns=application >"$repo/paquetes/flatpak.txt"
fi
[[ -r /etc/gamemode.ini ]] && mkdir -p "$repo/equipo/sistema" && cp /etc/gamemode.ini "$repo/equipo/sistema/"

"$repo/revisar.sh"
