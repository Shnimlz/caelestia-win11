#!/usr/bin/env bash
# Paquetes de idioma: un XML de Qt Linguist por idioma, en ~/.local/share/caelestia/idiomas. El inglés viene con los dots.
# Los demás se bajan de la última publicación, y `idiomas.sha256` dice cuáles hay y cuánto tienen que sumar.
#
#   idiomas.sh lista               instalados y publicados (JSON)
#   idiomas.sh instalar <código>   lo descarga, comprueba su suma y lo instala
#   idiomas.sh actualizar          pone al día los instalados
D="${XDG_DATA_HOME:-$HOME/.local/share}/caelestia"
aqui=$D/idiomas
repo=$(jq -r '.repo // empty' "$D/win11/version.json" 2>/dev/null); base="https://github.com/${repo:-Shnimlz/caelestia-win11}/releases/latest/download"
sumas() { curl -fsSL -m 10 "$base/idiomas.sha256" 2>/dev/null; }
instala() {
    local t suma
    [[ $1 =~ ^[a-z]{2,3}$ ]] || { echo "código no válido" >&2; return 2; }
    suma=$(sumas | awk -v f="idioma-$1.xml" '$2==f{print $1}')
    [[ -n $suma ]] || return 1
    mkdir -p "$aqui"; t=$(mktemp "$aqui/.baja.XXXXXX")
    if curl -fsSL -m 30 -o "$t" "$base/idioma-$1.xml" 2>/dev/null && [[ $(sha256sum "$t" | cut -d' ' -f1) == "$suma" ]]; then
        chmod 644 "$t"; mv "$t" "$aqui/$1.xml"
    else unlink "$t"; return 1; fi
}
instalados() { local f; for f in "$aqui"/*.xml; do [[ -e $f ]] && basename "$f" .xml; done; }
case "${1:-}" in
lista)
    r=$(sumas) || r=""
    jq -n --arg i "$(instalados)" --arg r "$r" '{instalados:($i|split("\n")|map(select(.!=""))),publicados:([$r|scan("idioma-([a-z]+)\\.xml")[0]])}' ;;
instalar) instala "${2:-}" ;;
actualizar) while IFS= read -r c; do instala "$c"; done < <(instalados) ;;
*) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
