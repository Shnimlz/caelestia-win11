#!/usr/bin/env bash
# Proxy del usuario: ajustes de GNOME/GTK y variables para la terminal y los navegadores (al volver a entrar).
# Uso: proxy.sh leer | proxy.sh poner <none|manual|auto> <host> <puerto> <excepciones con comas> <url del script>
G=org.gnome.system.proxy
f="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d/60-proxy.conf"
case "$1" in
leer)
    v() { gsettings get "$@" 2>/dev/null | sed "s/^'//;s/'$//"; }
    jq -n --arg modo "$(v $G mode)" --arg host "$(v $G.http host)" --arg puerto "$(v $G.http port)" --arg url "$(v $G autoconfig-url)" \
        --arg no "$(v $G ignore-hosts | tr -d "[]' ")" '{modo:$modo,host:$host,puerto:$puerto,url:$url,no:$no}' ;;
poner)
    gsettings set $G mode "$2"
    lista=$(printf '%s' "$5" | tr -d ' ' | jq -Rr 'split(",")|map(select(.!="")|"\u0027"+.+"\u0027")|"["+join(",")+"]"')
    if [[ $2 == manual ]]; then
        for p in http https; do gsettings set $G.$p host "$3"; gsettings set $G.$p port "$4"; done
        gsettings set $G ignore-hosts "$lista"
        mkdir -p "$(dirname "$f")"
        printf '# Escrito por Configuración > Red e Internet > Proxy\nhttp_proxy=http://%s:%s\nhttps_proxy=http://%s:%s\nno_proxy=%s\n' "$3" "$4" "$3" "$4" "$5" >"$f"
    else
        [[ $2 == auto ]] && gsettings set $G autoconfig-url "$6"
        rm -f "$f"
    fi ;;
esac
