#!/usr/bin/env bash
# Llaves SSH de tu usuario: las que pueden entrar en este equipo y la tuya para entrar en otros. No necesita permisos.
#   llaves.sh lista | agregar <texto> | github <usuario> | quitar <huella> | mia
set -uo pipefail
d=$HOME/.ssh f=$HOME/.ssh/authorized_keys
prepara() { mkdir -p "$d"; chmod 700 "$d"; touch "$f"; chmod 600 "$f"; }
huella() { ssh-keygen -lf - <<<"$1" 2>/dev/null; }
agrega() { # una llave por línea; se rechaza lo que no lo sea y no se repite
    local l n=0
    while IFS= read -r l; do
        [[ $l =~ ^(ssh-|ecdsa-|sk-)[a-z0-9@.-]+\ [A-Za-z0-9+/=]+ ]] && huella "$l" >/dev/null || continue
        n=$((n + 1)); prepara
        grep -qF -- "$(cut -d' ' -f2 <<<"$l")" "$f" || { [[ -s $f && -n $(tail -c1 "$f") ]] && echo >>"$f"; printf '%s\n' "$l" >>"$f"; }
    done
    ((n))
}
case ${1:-} in
lista)
    { while IFS= read -r l; do [[ $l && $l != \#* ]] && huella "$l"; done <"$f"; } 2>/dev/null |
        jq -Rn --arg m "$(cat "$d/id_ed25519.pub" 2>/dev/null)" '{entran:[inputs|capture("^(?<bits>\\d+) (?<huella>\\S+) (?<nombre>.*) \\((?<tipo>.*)\\)$")],mia:$m}' ;;
agregar) agrega <<<"${2:-}" ;;
github) [[ ${2:-} =~ ^[A-Za-z0-9-]{1,39}$ ]] && curl -fsSL -m 10 "https://github.com/$2.keys" | sed "s/\$/ $2@github/" | agrega ;;
quitar)
    t=$(mktemp "$d/.llaves.XXXXXX") || exit 1
    while IFS= read -r l || [[ $l ]]; do [[ $(huella "$l" | cut -d' ' -f2) == "${2:?}" ]] || printf '%s\n' "$l"; done <"$f" >"$t"
    chmod 600 "$t"; mv "$t" "$f" ;;
mia) prepara; [[ -e $d/id_ed25519 ]] || ssh-keygen -q -t ed25519 -N "" -f "$d/id_ed25519" ;;
*) sed -n '2,3s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
