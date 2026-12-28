#!/usr/bin/env bash
# Instala, actualiza y quita paquetes para Configuración, sin terminal. La contraseña la pide polkit y se escribe
# en el shell (fluent/Auth.qml), que se la pasa directamente: este script no la ve ni queda en su registro.
#
#   paquetes.sh lanzar <repos|aur|todo|instalar|quitar|huerfanos|cache|espejos|version|firmware> [paquete…]
#                                    con aur y todo, los paquetes son los que hay que saltarse
#   paquetes.sh estado               ruta del registro si hay algo en marcha
#   paquetes.sh previa <paquete…>    qué se iría al quitarlos (JSON, no cambia nada)
#   paquetes.sh huerfanos            dependencias que ya no usa nadie (JSON)
#
# La operación va suelta (setsid) y escribe en un archivo: si el shell se reinicia a mitad, pacman sigue.
set -uo pipefail
dir="${XDG_RUNTIME_DIR:-/run/user/$UID}/caelestia-paquetes"
log=$dir/registro
yo=$(readlink -f "$0")

retenidos=$(sed 's/#.*//' "$(dirname "$yo")/retenidos" 2>/dev/null | xargs | tr ' ' ',')

ayudante() { command -v paru || command -v yay; }

previa() { # nombre y tamaño de lo que se quitaría, o el motivo por el que no se puede
    local s
    if s=$(LC_ALL=C pacman -Rsp --print-format '%n %s' -- "$@" 2>&1); then
        jq -Rn '{error:"",lista:[inputs|split(" ")|{name:.[0],size:(.[1]|tonumber? // 0)}]}' <<<"$s"
    else
        jq -Rn '{error:([inputs|select(test("^(error|::)"))]|map(sub("^(error: |:: )";""))|join("\n")),lista:[]}' <<<"$s"
    fi
}

tarea() { # corre dentro del pseudoterminal, para que pacman dibuje sus barras
    stty cols 120 rows 50 2>/dev/null
    export LC_ALL=C
    local pac=(pkexec --disable-internal-agent /usr/bin/pacman --noconfirm --color never) h
    case $1 in
        repos) "${pac[@]}" -Syu ${retenidos:+--ignore "$retenidos"} ;;
        aur)
            shift
            retenidos=$(xargs <<<"${retenidos//,/ } $*" | tr ' ' ',')
            h=$(ayudante) || { echo "error: hace falta paru o yay"; return 1; }
            if [[ $h == *paru ]]; then
                "$h" -Sua ${retenidos:+--ignore "$retenidos"} --noconfirm --skipreview --sudo pkexec --sudoflags=--disable-internal-agent --color never
            else
                "$h" -Sua ${retenidos:+--ignore "$retenidos"} --noconfirm --answerdiff None --answerclean None --sudo pkexec --sudoflags=--disable-internal-agent --color never
            fi ;;
        todo) shift; tarea repos && { ayudante >/dev/null || return 0; echo "@@AUR@@"; tarea aur "$@"; } ;;
        instalar) shift; "${pac[@]}" -S --needed -- "$@" ;;
        quitar) shift; "${pac[@]}" -Rns -- "$@" ;;
        huerfanos)
            mapfile -t o < <(pacman -Qdtq)
            ((${#o[@]})) || { echo "No hay paquetes huérfanos."; return 0; }
            "${pac[@]}" -Rns -- "${o[@]}" ;;
        cache) pkexec --disable-internal-agent /usr/bin/paccache -rk2 ;;
        espejos) pkexec --disable-internal-agent /usr/bin/cachyos-rate-mirrors ;;
        version) # volver a un archivo de la caché de pacman o de lo compilado del AUR
            [[ -f ${2:-} && $2 == *.pkg.tar.zst ]] || { echo "error: no existe ${2:-}"; return 2; }
            "${pac[@]}" -U -- "$2" ;;
        firmware) # fwupd pide permiso por su cuenta; nunca se envían informes al fabricante
            local d c=0
            shift
            for d in "$@"; do
                fwupdmgr update "$d" --assume-yes --no-unreported-check --no-metadata-check --no-remote-check --no-reboot-check || c=$?
            done
            return $c ;;
        *) echo "error: orden desconocida: $1"; return 2 ;;
    esac
}

case ${1:-} in
    lanzar)
        shift
        mkdir -p "$dir" && chmod 700 "$dir"
        exec 9>"$dir/candado"
        flock -n 9 || { echo ocupado; exit 3; }
        : >"$log"
        # systemd-inhibit: que el equipo no se suspenda ni se apague a media instalación
        inhibe=()
        systemd-inhibit --what=sleep --mode=block --who=prueba --why=prueba true 2>/dev/null &&
            inhibe=(systemd-inhibit --what=shutdown:sleep:idle --mode=block --who=Configuración --why="Instalando paquetes")
        setsid -f "${inhibe[@]}" "$yo" _corre "$@" </dev/null >/dev/null 2>&1
        echo "$log" ;;
    _corre)
        shift
        printf '@@INICIO %s@@\n' "$*" >>"$log"
        orden=$(printf '%q ' "$yo" _tarea "$@")
        script -qefac "$orden" "$log" >/dev/null 2>&1 </dev/null
        codigo=$?
        printf '\n@@FIN %s@@\n' "$codigo" >>"$log" ;;
    _tarea) shift; tarea "$@" ;;
    estado)
        [[ -e $dir/candado ]] || exit 0
        exec 9>"$dir/candado"
        flock -n 9 || echo "$log" ;;
    previa) shift; previa "$@" ;;
    huerfanos)
        mapfile -t o < <(pacman -Qdtq 2>/dev/null)
        if ((${#o[@]})); then previa "${o[@]}"; else echo '{"error":"","lista":[]}'; fi ;;
    *) sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
