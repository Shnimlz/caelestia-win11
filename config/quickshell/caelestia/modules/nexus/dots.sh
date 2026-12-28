#!/usr/bin/env bash
# Actualiza estos dots desde sus publicaciones en GitHub. Cada una sale de un commit que pasó las pruebas.
#
#   dots.sh estado      versión instalada, archivos que has cambiado y resultado de la última actualización (JSON)
#   dots.sh buscar      última publicación (JSON)
#   dots.sh instalar    descarga, comprueba, guarda copia e instala; si el shell no arranca, vuelve atrás
#
# La instalación va suelta (setsid) porque reinicia el propio shell que la lanza.
set -uo pipefail
datos="${XDG_DATA_HOME:-$HOME/.local/share}/caelestia/win11"
estado="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/dots-win11.json"
yo=$(readlink -f "$0")
repo=$(jq -r '.repo // empty' "$datos/version.json" 2>/dev/null)
repo=${repo:-Shnimlz/caelestia-win11}

anota() { # paso, mensaje, versión
    mkdir -p "$(dirname "$estado")"
    jq -n --arg p "$1" --arg m "${2:-}" --arg v "${3:-}" --argjson t "$(date +%s)" '{paso:$p,mensaje:$m,version:$v,cuando:$t}' >"$estado.tmp" && mv "$estado.tmp" "$estado"
}

buscar() {
    local r v
    r=$(curl -fsSL -m 15 -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$repo/releases/latest" 2>/dev/null) ||
        { [[ $(curl -s -o /dev/null -m 8 -w '%{http_code}' "https://api.github.com/repos/$repo") == 200 ]] && echo '{"error":"sin-publicaciones"}' || echo '{"error":"sin-conexion"}'; return; }
    v=$(curl -fsSL -m 15 "$(jq -r '[.assets[]|select(.name=="version.json")][0].browser_download_url // "nada:"' <<<"$r")" 2>/dev/null) || v='{}'
    jq -n --argjson r "$r" --argjson v "$v" --arg repo "$repo" '{error:"",repo:$repo,version:$r.tag_name,commit:($v.commit // ""),fecha:($v.fecha // 0),shell:($v.shell // ""),
        notas:($r.body // ""),pagina:$r.html_url,publicada:$r.published_at,
        paquete:([$r.assets[]|select(.name|endswith(".tar.gz"))][0]|{url:(.browser_download_url // ""),size:(.size // 0)}),
        suma:([$r.assets[]|select(.name|endswith(".tar.gz.sha256"))][0].browser_download_url // "")}'
}

# Con una configuración que no carga, qs también sale con 0: lo que cuenta es lo que contesta
responde() { [[ $(timeout 3 qs -c caelestia ipc call drawers isOpen launcher 2>/dev/null) =~ ^(0|1|true|false)$ ]]; }

reinicia() {
    timeout 5 qs -c caelestia kill >/dev/null 2>&1
    for _ in {1..30}; do responde || break; sleep 0.2; done
    hyprctl reload >/dev/null 2>&1
    hyprctl eval 'hl.exec_cmd("caelestia shell start -d")' >/dev/null
    for _ in {1..50}; do responde && sleep 2 && responde && return 0; sleep 0.5; done
    return 1
}

instala() {
    local r url suma v copia
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/caelestia-dots.candado"
    flock -n 9 || exit 3
    d=$(mktemp -d); trap 'find "${d:?}" -depth -delete' EXIT # sin «local»: la trampa corre fuera de la función
    anota descarga
    r=$(buscar); url=$(jq -r '.paquete.url // ""' <<<"$r"); suma=$(jq -r '.suma // ""' <<<"$r"); v=$(jq -r '.version // ""' <<<"$r")
    [[ $url == "https://github.com/$repo/"* && $suma == "https://github.com/$repo/"* ]] || { anota error descarga; return 1; }
    curl -fsSL -m 300 -o "$d/dots.tar.gz" "$url" && curl -fsSL -m 20 -o "$d/suma" "$suma" || { anota error descarga; return 1; }
    anota comprueba "" "$v"
    [[ $(sha256sum "$d/dots.tar.gz" | cut -d' ' -f1) == "$(cut -d' ' -f1 "$d/suma")" ]] || { anota error suma "$v"; return 1; }
    mkdir "$d/x" && tar -xzf "$d/dots.tar.gz" -C "$d/x" --strip-components=1 && [[ -x $d/x/instalar.sh ]] || { anota error suma "$v"; return 1; }
    anota instala "" "$v"
    if ! copia=$("$d/x/instalar.sh" --shell --actualizar 2>"$d/error"); then
        anota error "$(tail -3 "$d/error")" "$v"; return 1
    fi
    anota reinicia "" "$v"
    if reinicia; then anota hecho "" "$v"; return 0; fi
    "$d/x/instalar.sh" --volver "$(tail -1 <<<"$copia")" >/dev/null 2>&1
    anota vuelto "" "$v"
    reinicia
}

case "${1:-}" in
estado)
    v=$(cat "$datos/version.json" 2>/dev/null) || v='{}'
    m=$(cd "$HOME" 2>/dev/null && sha256sum --quiet -c "$datos/manifiesto" 2>/dev/null | sed -E 's/: FAILED.*//' | jq -Rn '[inputs]')
    u=$(cat "$estado" 2>/dev/null) || u='null'
    jq -n --argjson v "$v" --argjson m "${m:-[]}" --argjson u "$u" --arg repo "$repo" '{version:($v.version // ""),commit:($v.commit // ""),fecha:($v.fecha // 0),repo:$repo,cambiados:$m,ultima:$u}' ;;
buscar) buscar ;;
instalar) setsid -f "$yo" _instala </dev/null >/dev/null 2>&1 ;;
_instala) instala ;;
*) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
