#!/usr/bin/env bash
# Instala o quita fuentes del usuario, en ~/.local/share/fonts. No toca las del sistema ni pide permisos.
# Uso: fuentes.sh instalar <archivo o zip…>   → una línea por resultado: ok|ya|no <TAB> familia o archivo <TAB> ruta
#      fuentes.sh quitar <archivo…>
D="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
una() {
    local f=$1 familia nombre
    # No basta la extensión: fontconfig tiene que entender el archivo
    familia=$(fc-scan --format '%{family[0]}\n' -- "$f" 2>/dev/null | head -1)
    [[ -n $familia ]] || { printf 'no\t%s\t\n' "$(basename "$f")"; return; }
    nombre=$(basename "$f")
    if [[ -e $D/$nombre ]] && cmp -s -- "$f" "$D/$nombre"; then printf 'ya\t%s\t%s\n' "$familia" "$D/$nombre"; return; fi
    mkdir -p "$D" && install -m 644 -- "$f" "$D/$nombre" && printf 'ok\t%s\t%s\n' "$familia" "$D/$nombre"
}
case "$1" in
instalar)
    shift
    for f in "$@"; do
        if [[ -d $f ]]; then
            while IFS= read -r -d '' x; do una "$x"; done < <(find "$f" -type f -iregex '.*\.\(ttf\|otf\|ttc\|otc\)' -print0)
            continue
        fi
        case "${f,,}" in
        *.zip | *.7z | *.tar.* | *.tgz | *.rar)
            t=$(mktemp -d); n=0
            bsdtar -xf "$f" -C "$t" 2>/dev/null
            while IFS= read -r -d '' x; do una "$x"; n=1; done < <(find "$t" -type f -iregex '.*\.\(ttf\|otf\|ttc\|otc\)' ! -path '*__MACOSX*' -print0)
            ((n)) || printf 'no\t%s\t\n' "$(basename "$f")"
            rm -rf -- "$t" ;;
        *) una "$f" ;;
        esac
    done
    fc-cache "$D" >/dev/null 2>&1 ;;
quitar)
    shift
    for f in "$@"; do
        r=$(realpath -m -- "$f")
        case "$r" in "$(realpath -m "$D")"/* | "$HOME/.fonts"/*) rm -f -- "$r" ;; esac
    done
    fc-cache "$D" >/dev/null 2>&1 ;;
esac
