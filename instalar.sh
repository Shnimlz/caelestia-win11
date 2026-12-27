#!/usr/bin/env bash
# Instala estos dots en tu $HOME. Antes guarda lo que vaya a sobrescribir.
#   ./instalar.sh             todo
#   ./instalar.sh --shell     solo el shell: barra, Inicio, Configuración y el plugin Aero
#   ./instalar.sh --simular   dice qué haría, sin tocar nada
#   ./instalar.sh --paquetes  además instala los paquetes imprescindibles (pide contraseña)
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
paquete=/etc/xdg/quickshell/caelestia
copia="$HOME/.local/share/caelestia-respaldos/$(date +%F-%H%M%S)-antes-de-instalar"
solo_shell=0 simular=0 paquetes=0
for a in "$@"; do
    case $a in
        --shell) solo_shell=1 ;;
        --simular) simular=1 ;;
        --paquetes) paquetes=1 ;;
        *) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
done

[[ $EUID -eq 0 ]] && { echo "Ejecútalo con tu usuario, no como root."; exit 1; }

if ((paquetes && !simular)); then
    ayudante=$(command -v paru || command -v yay || true)
    [[ -n $ayudante ]] || { echo "Hace falta paru o yay."; exit 1; }
    "$ayudante" -S --needed aur/ftxui # el ftxui-git de CachyOS trae las bibliotecas vacías y el cli no enlaza
    "$ayudante" -S --needed hyprland caelestia-shell-plugins-git caelestia-cli-git quickshell-git ttf-selawik \
        jq rsync grim slurp wl-clipboard cliphist pacman-contrib expac xdg-utils polkit-gnome
fi

[[ -d $paquete ]] || { echo "Falta el shell de Caelestia ($paquete). Prueba con --paquetes."; exit 1; }

# Desde la r378 los colores son un módulo en C++ y el cli tiene otra sintaxis
if [[ -e $paquete/services/Colours.qml ]]; then
    echo "Tu versión del shell es anterior a la r378 y la barra no arrancaría. Actualiza antes"
    echo "caelestia-shell-plugins-git y caelestia-cli-git. No se ha tocado nada."
    exit 1
fi

# Copia un archivo del repo a su sitio, con $HOME resuelto y guardando el anterior
pon() {
    local de=$1 a=$2 tmp
    tmp=$(mktemp)
    if grep -Iq . "$de" && [[ $de == */config/fish/* || $de == */config/yazi/* ]]; then
        cp -- "$de" "$tmp" # fish y yazi ya entienden $HOME
    elif grep -Iq '\$HOME' "$de" && [[ $de == *.ghostty || $de == *.json || $de == *.ini ]]; then
        sed "s#\$HOME#$HOME#g" "$de" >"$tmp"
    else
        cp -- "$de" "$tmp"
    fi
    if [[ -e $a ]] && cmp -s "$tmp" "$a"; then rm -f "$tmp"; return; fi
    if ((simular)); then
        [[ -e $a ]] && echo "cambiaría  ${a/#$HOME/\~}" || echo "crearía    ${a/#$HOME/\~}"
        rm -f "$tmp"; return
    fi
    if [[ -e $a && ! -L $a ]]; then
        mkdir -p "$copia/$(dirname "${a#"$HOME"/}")"
        cp -a -- "$a" "$copia/${a#"$HOME"/}"
    fi
    # Si una carpeta de por medio es un enlace al paquete, se cambia por una de verdad
    local d; d=$(dirname "$a")
    while [[ $d != "$HOME" && $d != / ]]; do [[ -L $d ]] && unlink "$d"; d=$(dirname "$d"); done
    mkdir -p "$(dirname "$a")"
    [[ -L $a ]] && unlink "$a"
    install -m "$(stat -c %a "$de")" "$tmp" "$a"
    rm -f "$tmp"
}

# El shell propio tapa al del paquete archivo a archivo; lo que no se cambia se enlaza
enlaza() {
    local de=$1 a=$2 x n
    [[ -e $a/.completo ]] && return # carpeta entera propia: no se mezcla nada
    for x in "$de"/*; do
        n=$(basename "$x")
        if [[ -d $a/$n && ! -L $a/$n ]]; then
            enlaza "$x" "$a/$n"
        elif [[ ! -e $a/$n ]]; then
            ((simular)) && continue
            mkdir -p "$a"
            ln -sfn "$x" "$a/$n"
        fi
    done
}

while IFS= read -r -d '' f; do
    rel=${f#"$repo"/}
    if ((solo_shell)); then
        case $rel in
            config/quickshell/* | config/caelestia/monitors/Windows11/* | local/share/caelestia/plugins/shni-aero/*) ;;
            *) continue ;;
        esac
    fi
    pon "$f" "$HOME/.$rel"
done < <(find "$repo/config" "$repo/local" -type f -print0 | sort -z)

enlaza "$paquete" "$HOME/.config/quickshell/caelestia"

if ((solo_shell)); then
    echo
    echo "Falta añadir a tu hypr-user.lua los atajos de Aero y la última línea (hypr-settings);"
    echo "están en config/caelestia/hypr-user.lua. Y activa «Aero» en Configuración > Aplicaciones > Extensiones."
fi
((simular)) && { echo "Simulación: no se ha tocado nada."; exit 0; }
[[ -d $copia ]] && echo "Lo que había está en ${copia/#$HOME/\~}"
echo "Hecho. Reinicia el shell:  caelestia shell restart -d"
