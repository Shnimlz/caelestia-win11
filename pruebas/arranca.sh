#!/usr/bin/env bash
# Arranca el shell sin pantalla y abre todas las páginas, en español y en inglés. Falla si algo no carga.
#   pruebas/arranca.sh [paquete del shell]    por defecto /etc/xdg/quickshell/caelestia
# Usa sway en modo «headless» y dibuja por software: no necesita tarjeta gráfica ni sesión.
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
paquete=${1:-/etc/xdg/quickshell/caelestia}
sale=${SALIDA:-$repo/salida}
mkdir -p "$sale"
t=$(mktemp -d)
export HOME="$t/casa" XDG_RUNTIME_DIR="$t/run" CAELESTIA_PAQUETE="$paquete"
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe QT_QPA_PLATFORM=wayland LANG=C.UTF-8
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SYSTEM_BUS_ADDRESS
mkdir -p "$HOME" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
pids=()
acaba() { for p in "${pids[@]}"; do kill "$p" 2>/dev/null; done; }
trap acaba EXIT

"$repo/instalar.sh" >"$sale/instalar.txt" 2>&1 </dev/null || { cat "$sale/instalar.txt"; exit 1; }
if command -v magick >/dev/null; then
    magick -size 640x360 gradient:'#27405f'-'#101820' "$HOME/fondo.png"
    mkdir -p "$XDG_STATE_HOME/caelestia/wallpaper"; echo -n "$HOME/fondo.png" >"$XDG_STATE_HOME/caelestia/wallpaper/path.txt"
fi

mkdir -p "$XDG_DATA_HOME/caelestia/idiomas"; cp "$repo"/idiomas/*.xml "$XDG_DATA_HOME/caelestia/idiomas/"
dbus-daemon --session --print-address=3 --print-pid=4 --fork 3>"$t/dir" 4>"$t/pid"
DBUS_SESSION_BUS_ADDRESS=$(cat "$t/dir"); export DBUS_SESSION_BUS_ADDRESS; pids+=("$(cat "$t/pid")")
printf 'output HEADLESS-1 resolution 1600x900\ndefault_border none\nfor_window [app_id=".*"] floating enable\n' >"$t/sway"
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c "$t/sway" >"$sale/sway.txt" 2>&1 & pids+=($!)
w=""
for _ in {1..50}; do w=$(find "$XDG_RUNTIME_DIR" -name 'wayland-*' ! -name '*.lock' | head -1); [[ -n $w ]] && break; sleep 0.1; done
[[ -n $w ]] || { echo "sway no arrancó"; tail -5 "$sale/sway.txt"; exit 1; }
export WAYLAND_DISPLAY=${w##*/}

qsc() { timeout 8 qs -c caelestia "$@"; }
limpio() { sed 's/\x1b\[[0-9;]*m//g' "$1"; }
rutas() { # todas las páginas del buscador de Configuración y sus secciones
    python3 -I - "$repo/config/quickshell/caelestia/modules/nexus/PageRegistry.qml" <<'P'
import re, sys
s = open(sys.argv[1]).read()
r = re.findall(r'\{ id: "(\w+)", label', s) + re.findall(r'^\s*\["([\w./]+)", ', s, re.M)
print("\n".join(dict.fromkeys(r)))
P
}
mal=0
recorre() { # idioma
    local reg="$sale/shell-$1.txt" ruta p n=0
    jq --arg l "$1" '.general.language=$l' "$HOME/.config/caelestia/shell.json" >"$t/j" && cp "$t/j" "$HOME/.config/caelestia/shell.json"
    qs -c caelestia -n >"$reg" 2>&1 & p=$!; pids+=("$p")
    for _ in {1..150}; do grep -aqE 'Configuration Loaded|Failed to load' "$reg" && break; kill -0 "$p" 2>/dev/null || break; sleep 0.2; done
    if ! grep -aq 'Configuration Loaded' "$reg"; then echo "MAL   $1: el shell no carga"; limpio "$reg" | grep -aE 'ERROR|caused by' | tail -15; mal=1; return; fi
    while IFS= read -r ruta; do
        qsc ipc call nexus openPage "$ruta" >/dev/null 2>&1 || { echo "MAL   $1: no se abre $ruta"; mal=1; }
        n=$((n + 1)); sleep "${ESPERA:-0.35}"
        case $ruta in home | updates | apps/apps.predeterminadas) sleep 0.8; grim "$sale/$1-${ruta//\//_}.png" 2>/dev/null ;; esac
    done < <(rutas)
    for ruta in processes performance history startup users details services settings; do
        qsc ipc call win11 taskManager $ruta >/dev/null 2>&1 || { echo "MAL   $1: administrador de tareas, $ruta"; mal=1; }
        n=$((n + 1)); sleep 0.5
    done
    grim "$sale/$1-tareas.png" 2>/dev/null
    for ruta in menu run quickSettings; do qsc ipc call win11 $ruta >/dev/null 2>&1; sleep 0.6; qsc ipc call win11 $ruta >/dev/null 2>&1; done
    kill -0 "$p" 2>/dev/null || { echo "MAL   $1: el shell se cerró a mitad"; tail -5 "$reg"; mal=1; }
    # Fallos de código. Los avisos que da el entorno sin Hyprland ni servicios del sistema están en avisos.txt.
    if limpio "$reg" | grep -aE 'TypeError|ReferenceError|is not a type|is not defined|nable to assign|Cannot |Binding loop|no devolvió JSON' | grep -avEf "$repo/pruebas/avisos.txt" | sort | uniq -c | sort -rn >"$sale/errores-$1.txt" && [[ -s $sale/errores-$1.txt ]]; then
        echo "MAL   $1: errores al abrir páginas"; head -25 "$sale/errores-$1.txt" | cut -c1-260; mal=1
    else
        echo "bien  $1: $n páginas"
    fi
    kill "$p"; wait "$p" 2>/dev/null
}
aplicacion() { # fotos o notas, con un archivo
    local reg="$sale/$1.txt" p
    QML_IMPORT_PATH="$HOME/.config/quickshell/caelestia/qml" CAELESTIA_ABRIR=$2 qs -p "$HOME/.config/quickshell/caelestia/$1.qml" >"$reg" 2>&1 & p=$!; pids+=("$p")
    for _ in {1..60}; do grep -aqE 'Configuration Loaded|Failed to load' "$reg" && break; sleep 0.2; done; sleep 1.5
    grim "$sale/$1.png" 2>/dev/null
    if grep -aq 'Configuration Loaded' "$reg" && kill -0 "$p" 2>/dev/null && ! grep -aqE 'TypeError|ReferenceError' <<<"$(limpio "$reg")"; then echo "bien  $1"; else echo "MAL   $1"; limpio "$reg" | grep -aE 'ERROR|Error|caused' | tail -8; mal=1; fi
    kill "$p"
}
for i in ${IDIOMAS:-es en}; do recorre "$i"; done
aplicacion fotos "$HOME/fondo.png"
aplicacion notas "$repo/LICENSE"
exit $mal
