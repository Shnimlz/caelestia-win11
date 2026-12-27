#!/usr/bin/env bash
# Resuelve un .pacnew o .pacsave de /etc. Corre como root (pkexec) y solo acepta estas dos órdenes:
#   pacnew.sh usar <archivo.pacnew>        pone el nuevo y guarda el que había como .anterior
#   pacnew.sh conservar <archivo.pacnew>   deja el que había y aparta el nuevo
# Nada se borra: lo que se aparta queda en /var/lib/caelestia-pacnew.
set -eu
PATH=/usr/bin
[[ $EUID -eq 0 ]] || { echo "hace falta ser root" >&2; exit 1; }
f=$(realpath -e -- "${2:-}") || exit 2
[[ $f =~ ^/etc/.+\.(pacnew|pacsave|pacorig)$ && -f $f && ! -L $2 ]] || { echo "archivo no válido" >&2; exit 2; }
actual=${f%.*}
aparta() { # archivo
    local d
    d="/var/lib/caelestia-pacnew/$(date +%F-%H%M%S)$(dirname "$1")"
    mkdir -p "$d"; chmod 700 /var/lib/caelestia-pacnew
    mv -- "$1" "$d/"
}
case ${1:-} in
usar)
    # Mismos dueño y permisos que el que se usa ahora
    if [[ -e $actual ]]; then
        chown --reference="$actual" -- "$f"; chmod --reference="$actual" -- "$f"
        aparta "$actual"
    fi
    mv -- "$f" "$actual" ;;
conservar) aparta "$f" ;;
*) exit 2 ;;
esac
