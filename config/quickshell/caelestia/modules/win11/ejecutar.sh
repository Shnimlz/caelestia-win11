#!/usr/bin/env bash
# Lo que Win+R necesita saber del sistema.
# Uso: ejecutar.sh que <orden> [carpeta]   → carpeta | archivo | grafico | consola | nada
#      ejecutar.sh rutas <principio>       → rutas y programas que empiezan así
#      ejecutar.sh consola <orden>         → la ejecuta y espera a Intro (dentro de una terminal)
case "$1" in
que)
    o=$2
    [[ -d $o ]] && { echo carpeta; exit; }
    [[ -f $o && ! -x $o ]] && { echo archivo; exit; }
    p=$(command -v -- "${o%% *}" 2>/dev/null) || p=""
    [[ -x $o ]] && p=$o
    [[ -n $p && -x $p ]] || { echo nada; exit; }
    # ¿Abre ventanas? Un programa se mira por sus bibliotecas; un guion, por lo que lanza
    p=$(readlink -f "$p")
    if [[ $(head -c 4 "$p" 2>/dev/null | tr -d '\0') == $'\x7fELF' ]]; then
        LC_ALL=C ldd "$p" 2>/dev/null | grep -qE 'lib(X11|wayland-client|Qt[56]Gui|gtk-[34]|SDL[23]|GLX|glfw|cef|webkit)' && echo grafico || echo consola
    elif head -c 20000 "$p" | grep -aqiE 'electron|gtk|qt[56]|wayland|DISPLAY|java |\.AppImage|/opt/|flatpak run'; then echo grafico
    else echo consola; fi ;;
rutas)
    q=${2/#\~/$HOME}
    if [[ $q == */* ]]; then
        compgen -f -- "$q" | head -30 | while IFS= read -r f; do [[ -d $f ]] && echo "$f/" || echo "$f"; done
    elif ((${#q} >= 2)); then
        compgen -c -- "$q" | grep -vE '^[_.]' | sort -u | awk '{print length, $0}' | sort -n | cut -d' ' -f2- | head -8
    fi ;;
consola)
    bash -c "$2"; r=$?
    printf '\n\033[2m%s\033[0m' "${3:-Intro para cerrar}"
    ((r)) && printf ' (%s)' "$r"
    read -r _ ;;
esac
