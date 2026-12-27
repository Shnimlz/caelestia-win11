#!/usr/bin/env bash
# Paquetes de idioma de estos dots. Uno es un JSON con los textos; los instalados están en
# ~/.local/share/caelestia/idiomas y los que vienen con la versión, en ~/.local/share/caelestia/win11/idiomas.
#
#   idiomas.sh lista            instalados y disponibles, también los de la última publicación (JSON)
#   idiomas.sh instalar <código>
#   idiomas.sh quitar <código>
D="${XDG_DATA_HOME:-$HOME/.local/share}/caelestia"
aqui=$D/idiomas; trae=$D/win11/idiomas
repo=$(jq -r '.repo // empty' "$D/win11/version.json" 2>/dev/null); base="https://github.com/${repo:-Shnimlz/caelestia-win11}/releases/latest/download"
[[ ${2:-es} =~ ^[a-z]{2,3}$ ]] || { echo "código no válido" >&2; exit 2; }
ficha() { jq -c --arg o "$2" '{codigo,nombre,version,paquetes:(.paquetes // []),dots:(.dots|length),shell:(.shell|length),origen:$o}' "$1" 2>/dev/null; }
case "$1" in
lista)
    {
        for f in "$aqui"/*.json; do [[ -e $f ]] && ficha "$f" instalado; done
        for f in "$trae"/*.json; do [[ -e $f ]] && ficha "$f" incluido; done
        curl -fsSL -m 6 "$base/idiomas.json" 2>/dev/null | jq -c '.[]|.origen="red"' 2>/dev/null
    } | jq -s --argjson inst "$(pacman -Qq 2>/dev/null | jq -Rn '[inputs]')" 'group_by(.codigo)|map({codigo:.[0].codigo,nombre:.[0].nombre,dots:(map(.dots)|max),shell:(map(.shell)|max),
        instalado:any(.origen=="instalado"),version:((map(select(.origen=="instalado"))[0].version) // ""),nueva:(map(.version)|max),
        paquetes:((.[0].paquetes)|map({name:.,puesto:(. as $p|$inst|index($p)!=null)}))})' ;;
instalar)
    mkdir -p "$aqui"; t=$(mktemp); trap 'rm -f "$t"' EXIT
    curl -fsSL -m 20 -o "$t" "$base/idioma-$2.json" 2>/dev/null && jq -e --arg c "$2" '.codigo==$c and (.dots|type=="object")' "$t" >/dev/null 2>&1 || cp "$trae/$2.json" "$t" 2>/dev/null || exit 1
    # Entre el de la red y el incluido, el más nuevo
    [[ -e $trae/$2.json && $(jq -r .version "$trae/$2.json") > $(jq -r .version "$t") ]] && cp "$trae/$2.json" "$t"
    install -m 644 "$t" "$aqui/$2.json" ;;
quitar) rm -f "$aqui/$2.json" ;;
*) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
