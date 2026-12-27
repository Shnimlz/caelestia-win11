#!/usr/bin/env bash
# Lo que el administrador de tareas hace con los procesos.
# Uso: acciones.sh terminar <pid…> | eficiencia <si|no> <pid…> | prioridad <nice> <pid> | afinidad <lista> <pid>
#      | volcado <pid> <carpeta> | arranque <archivo> <id> <on|off>
set -u
inicio() { sed 's/.*) //' "/proc/$1/stat" 2>/dev/null | cut -d' ' -f20; }

que=$1; shift
case "$que" in
terminar)
    # Primero se pide por las buenas; a los 3 s, lo que siga vivo (y sea el mismo proceso) se mata
    declare -A era
    for p in "$@"; do era[$p]=$(inicio "$p"); done
    kill -TERM "$@" 2>/dev/null
    for _ in {1..15}; do
        vivos=()
        for p in "$@"; do [[ -n ${era[$p]} && $(inicio "$p") == "${era[$p]}" ]] && ! grep -qs '^State:.Z' "/proc/$p/status" && vivos+=("$p"); done
        ((${#vivos[@]})) || exit 0
        sleep 0.2
    done
    kill -KILL "${vivos[@]}" 2>/dev/null ;;
eficiencia)
    # SCHED_IDLE solo usa el procesador que nadie quiere y, al revés que `nice`, se quita sin ser root
    modo=$1; shift
    for p in "$@"; do
        for t in /proc/"$p"/task/*; do
            t=${t##*/}
            if [[ $modo == si ]]; then chrt -i -p 0 "$t"; else chrt -o -p 0 "$t"; fi
        done
        if [[ $modo == si ]]; then ionice -c3 -p "$p"; else ionice -c2 -n4 -p "$p"; fi
    done 2>/dev/null ;;
prioridad)
    renice -n "$1" -p "$2" >/dev/null 2>&1 || pkexec renice -n "$1" -p "$2" >/dev/null ;;
afinidad)
    taskset -a -c -p "$1" "$2" >/dev/null 2>&1 || pkexec taskset -a -c -p "$1" "$2" >/dev/null ;;
volcado)
    # El kernel solo deja leer la memoria de otro programa a root (ptrace_scope)
    mkdir -p "$2"
    f="$2/$(cat "/proc/$1/comm" 2>/dev/null | tr -c 'A-Za-z0-9_\n-' _)"
    # shellcheck disable=SC2016 # se expande dentro del sh de root
    pkexec sh -c 'gcore -o "$1" "$2" >/dev/null 2>&1 && chown "$3" "$1.$2"' _ "$f" "$1" "$(id -u):$(id -g)" && echo "$f.$1" ;;
arranque)
    # Para apagar una entrada del sistema se copia a tu carpeta con Hidden=true, como hacen los escritorios
    d="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"; f="$d/$2"
    mkdir -p "$d"
    [[ -e $f ]] || cp "$1" "$f"
    sed -i '/^Hidden=/d' "$f"
    [[ $3 == off ]] && sed -i '/^\[Desktop Entry\]/a Hidden=true' "$f"
    true ;;
*) echo "orden desconocida: $que" >&2; exit 2 ;;
esac
