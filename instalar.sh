#!/usr/bin/env bash
# Instala estos dots en tu $HOME. No borra nada: lo que sustituye o sobra pasa a una copia de seguridad.
#   ./instalar.sh             todo
#   ./instalar.sh --shell     solo el shell: barra, Inicio, Configuración, Administrador de tareas y Aero
#   ./instalar.sh --simular   dice qué haría, sin tocar nada
#   ./instalar.sh --paquetes  además instala los paquetes imprescindibles (pide contraseña)
#   ./instalar.sh --mi-equipo además lo de mi hardware (equipo/): monitor, audio y discos. No es para el tuyo.
#   ./instalar.sh --volver <copia>   deshace una instalación con su copia de seguridad
# Para quitarlo todo: ./desinstalar.sh
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
paquete=${CAELESTIA_PAQUETE:-/etc/xdg/quickshell/caelestia}
datos="$HOME/.local/share/caelestia/win11" # versión instalada, manifiesto e idiomas que trae
idiomas="$HOME/.local/share/caelestia/idiomas"
propio="$HOME/.config/quickshell/caelestia"
copia="$HOME/.local/share/caelestia-respaldos/$(date +%F-%H%M%S)-antes-de-instalar"
solo_shell=0 simular=0 paquetes=0 actualizar=0 equipo=0 volver=""
while (($#)); do
    case $1 in
        --shell) solo_shell=1 ;;
        --simular) simular=1 ;;
        --paquetes) paquetes=1 ;;
        --mi-equipo) equipo=1 ;;
        --actualizar) actualizar=1 ;; # la usa Linux Update: solo escribe la ruta de la copia
        --volver) volver=${2:?falta la carpeta de la copia}; shift ;;
        *) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
    shift
done

[[ $EUID -eq 0 ]] && { echo "Ejecútalo con tu usuario, no como root." >&2; exit 1; }

# Mueve un archivo de $HOME a una carpeta, con su misma ruta dentro
aparta() {
    local rel=$1 a=$2
    [[ -n $rel && $rel != /* && $rel != *..* && -f $HOME/$rel && ! -L $HOME/$rel ]] || return 0
    mkdir -p "$a/$(dirname "$rel")"
    mv -- "$HOME/$rel" "$a/$rel"
}

# ¿Es un enlace que puso este instalador, hacia el paquete del shell?
del_paquete() { [[ $(readlink -m -- "$1") == "$(readlink -m -- "$paquete")"* ]]; }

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

# Enlaces nuestros que apuntaban a algo que el paquete ya no trae
limpia_enlaces() {
    [[ -d $propio ]] || return 0
    find "$propio" -xtype l -print0 | while IFS= read -r -d '' l; do if del_paquete "$l"; then unlink "$l"; fi; done
}

if [[ -n $volver ]]; then
    volver=$(cd "$volver" && pwd) || exit 1
    if [[ -e $volver/.nuevos ]]; then
        while IFS= read -r f; do aparta "$f" "$volver/.quitados"; done <"$volver/.nuevos"
    fi
    while IFS= read -r -d '' f; do
        f=${f#./}
        mkdir -p "$HOME/$(dirname "$f")"
        if [[ -L $volver/$f && -d $HOME/$f && ! -L $HOME/$f ]]; then # donde tenías un enlace a una carpeta
            mkdir -p "$volver/.quitados/$(dirname "$f")"
            mv -- "$HOME/$f" "$volver/.quitados/$f"
        fi
        cp -a --remove-destination -- "$volver/$f" "$HOME/$f"
    done < <(cd "$volver" && find . \( -path ./.quitados -o -path ./.config-completa \) -prune -o \( -type f -o -type l \) ! -name .nuevos ! -name .instalador -print0)
    limpia_enlaces
    [[ -d $propio && -d $paquete ]] && enlaza "$paquete" "$propio"
    echo "Restaurado desde ${volver/#$HOME/\~}. Reinicia el shell:  caelestia shell restart -d"
    exit 0
fi

if ((paquetes && !simular)); then
    ayudante=$(command -v paru || command -v yay || true)
    [[ -n $ayudante ]] || { echo "Hace falta paru o yay." >&2; exit 1; }
    "$ayudante" -S --needed aur/ftxui # el ftxui-git de CachyOS trae las bibliotecas vacías y el cli no enlaza
    "$ayudante" -S --needed hyprland caelestia-shell-plugins-git caelestia-cli-git quickshell-git ttf-selawik \
        jq rsync grim slurp wl-clipboard cliphist pacman-contrib expac xdg-utils xdg-user-dirs polkit-gnome python \
        python-gobject accountsservice iproute2 util-linux xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
        ghostty fish starship fastfetch mpv pwvucontrol
fi

[[ -d $paquete ]] || { echo "Falta el shell de Caelestia ($paquete). Prueba con --paquetes." >&2; exit 1; }

# Desde la r378 los colores son un módulo en C++ y el cli tiene otra sintaxis
if [[ -e $paquete/services/Colours.qml ]]; then
    echo "Tu versión del shell es anterior a la r378 y la barra no arrancaría. Actualiza antes" >&2
    echo "caelestia-shell-plugins-git y caelestia-cli-git. No se ha tocado nada." >&2
    exit 1
fi

trabajo=$(mktemp -d)
puestos=$trabajo/puestos
tmp=$trabajo/archivo
: >"$puestos"
: >"$tmp"
trap 'unlink "$puestos"; unlink "$tmp"; rmdir "$trabajo"' EXIT

abre_copia() {
    [[ -e $copia/.instalador ]] && return
    mkdir -p "$copia"
    date +%s >"$copia/.instalador"
}

# A la copia, si había algo; si no, se anota como nuevo
guarda() {
    local a=$1 rel=${1#"$HOME"/}
    abre_copia
    if [[ -L $a ]] && del_paquete "$a"; then
        printf '%s\n' "$rel" >>"$copia/.nuevos"
    elif [[ -e $a || -L $a ]]; then
        mkdir -p "$copia/$(dirname "$rel")"
        cp -a -- "$a" "$copia/$rel"
    else
        printf '%s\n' "$rel" >>"$copia/.nuevos"
    fi
}

# Una carpeta de por medio que es un enlace se cambia por una de verdad. Si apuntaba a otro sitio (tus propios
# dots, por ejemplo), el enlace va a la copia y su contenido se conserva: a donde apunta no se le toca nada.
despeja() {
    local d=$1 destino
    [[ $d == "$HOME" || $d == / ]] && return
    despeja "$(dirname "$d")"
    [[ -L $d ]] || return 0
    if del_paquete "$d"; then unlink "$d"; return; fi
    destino=$(readlink -f -- "$d")
    guarda "$d"
    unlink "$d"
    mkdir -p "$d"
    [[ -d $destino ]] && cp -a -- "$destino/." "$d/"
    ((actualizar)) || echo "Aviso: ${d/#$HOME/\~} era un enlace a $destino. Ahora es una carpeta; el enlace está en la copia."
}

# Copia un archivo del repo a su sitio, con $HOME resuelto y guardando el anterior
pon() {
    local de=$1 a=$2
    printf '%s\n' "${a#"$HOME"/}" >>"$puestos"
    # fish y yazi ya entienden $HOME; en estos otros hay que escribir la ruta
    if [[ $de == *.ghostty || $de == *.json || $de == *.ini || $de == */caelestia/shell.qml ]]; then
        sed "s#\$HOME#$HOME#g" "$de" >"$tmp"
    else
        cat -- "$de" >"$tmp"
    fi
    if [[ -e $a && ! -L $a ]] && cmp -s "$tmp" "$a"; then return; fi
    if ((simular)); then
        if [[ -e $a ]]; then echo "cambiaría  ${a/#$HOME/\~}"; else echo "crearía    ${a/#$HOME/\~}"; fi
        return
    fi
    despeja "$(dirname "$a")"
    guarda "$a"
    mkdir -p "$(dirname "$a")"
    [[ -L $a ]] && unlink "$a"
    install -m "$(stat -c %a "$de")" "$tmp" "$a"
}

# Copia entera de ~/.config. En Btrfs y XFS no ocupa nada (reflink); si no, solo lo que se sustituye.
if ((!simular && !solo_shell && !actualizar)); then
    abre_copia
    if cp --reflink=always -- "$copia/.instalador" "$copia/.prueba" 2>/dev/null; then
        unlink "$copia/.prueba"
        cp -a --reflink=always -- "$HOME/.config" "$copia/.config-completa" 2>/dev/null || true
        echo "Copia de todo tu ~/.config en ${copia/#$HOME/\~}/.config-completa"
    fi
fi

raices=("$repo/config" "$repo/local")
((equipo)) && raices+=("$repo/equipo/config" "$repo/equipo/local")
while IFS= read -r -d '' f; do
    rel=${f#"$repo"/}
    rel=${rel#equipo/}
    if ((solo_shell)); then
        case $rel in
            config/quickshell/* | config/caelestia/monitors/Windows11/* | config/caelestia/win11.lua | local/share/caelestia/plugins/shni-aero/* | local/bin/caelestia-win11) ;;
            *) continue ;;
        esac
    fi
    # Tus ajustes no se pisan al reinstalar: los del repo son solo un punto de partida
    if [[ $rel == config/caelestia/@(shell|taskbar-pins|plugins).json && -e $datos/version.json && -e $HOME/.$rel ]]; then continue; fi
    pon "$f" "$HOME/.$rel"
done < <(find "${raices[@]}" -type f -print0 | sort -z)

# Idiomas: los que trae esta versión, y al día los instalados. La primera vez, español e inglés.
hay=$(find "$idiomas" -name '*.json' 2>/dev/null | head -1 || true)
for f in "$repo"/idiomas/*.json; do
    n=$(basename "$f")
    pon "$f" "$datos/idiomas/$n"
    if [[ -e $idiomas/$n || (-z $hay && $n =~ ^(es|en)\.json$) ]]; then pon "$f" "$idiomas/$n"; fi
done

if ((!simular)); then
    # Lo que puso una versión anterior y esta ya no trae, a la copia
    if [[ -e $datos/manifiesto ]]; then
        while IFS= read -r f; do
            [[ $f == .config/quickshell/caelestia/* || $f == .local/share/caelestia/plugins/shni-aero/* ]] || continue
            grep -qxF -- "$f" "$puestos" || { abre_copia; aparta "$f" "$copia"; }
        done < <(sed -E 's/^[0-9a-f]+ [ *]//' "$datos/manifiesto")
    fi
    # Las sumas de lo instalado: así Linux Update sabe qué has cambiado tú
    mkdir -p "$datos"
    guarda "$datos/manifiesto" # al volver atrás tiene que decir la versión que era
    guarda "$datos/version.json"
    (cd "$HOME" && grep -E '^\.config/quickshell/|/monitors/Windows11/|/win11\.lua$|/shni-aero/' "$puestos" | sort -u | tr '\n' '\0' | xargs -0 sha256sum) >"$datos/manifiesto"
    if [[ -e $repo/version.json ]]; then
        cp "$repo/version.json" "$datos/version.json"
    else
        "$repo/pruebas/version.sh" >"$datos/version.json"
    fi
    install -m 755 "$repo/instalar.sh" "$repo/desinstalar.sh" "$datos/"
    limpia_enlaces
fi
enlaza "$paquete" "$propio"

if ((actualizar)); then
    abre_copia
    echo "$copia"
    exit 0
fi
((simular)) && { echo "Simulación: no se ha tocado nada."; exit 0; }
if ((solo_shell)); then
    echo
    echo "Falta que tu hypr-user.lua cargue los atajos:  pcall(require, \"win11\")"
    echo "y, al final del todo, lo que se cambia en Configuración:  pcall(require, \"hypr-settings\")"
    echo "Y activa «Aero» en Configuración > Aplicaciones > Extensiones."
fi
[[ -d $copia ]] && echo "Lo que había está en ${copia/#$HOME/\~}"

# Las aplicaciones que completan los dots: también están en Configuración > Aplicaciones > Recomendadas
if [[ -t 0 && -t 1 ]]; then
    echo
    echo "¿Quieres instalar también estas aplicaciones? Se bajan de la página oficial de cada una, sin contraseña:"
    echo "  arke       Explorador de archivos (para Linux solo hay versiones de prueba)"
    echo "  helium     Navegador basado en Chromium, sin servicios de Google"
    echo "  artcraft   Oficina y edición libres: documentos, hojas, fotos, vídeo y sonido"
    echo "  waywallen  Fondos animados; los de Wallpaper Engine hay que tenerlos en Steam"
    read -rp "Escribe «todas», sus nombres separados por espacios, o Intro para ninguna: " cuales
    [[ $cuales == todas ]] && cuales="arke helium artcraft waywallen"
    if [[ -n $cuales ]]; then
        read -ra lista <<<"$cuales"
        "$propio/modules/nexus/apps.py" instalar "${lista[@]}" |
            jq -r --unbuffered 'if .paso=="error" then "\n\(.app): \(.error)" elif .paso=="hecho" then "\n\(.app): instalada (\(.version))" else "\r\(.app): \(.pct|floor) %   " end' --join-output || true
        echo
    fi
fi
echo "Hecho. Reinicia el shell:  caelestia shell restart -d"
echo "Si es la primera vez, cierra la sesión y entra en Hyprland. Lo demás se hace desde Configuración (Super+I)."
