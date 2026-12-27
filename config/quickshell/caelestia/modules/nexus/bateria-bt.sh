#!/usr/bin/env bash
# Batería de los audífonos Bluetooth: enciende o apaga el perfil de llamadas (HFP) en WirePlumber.
# Uso: bateria-bt.sh estado | encender | apagar
d="${XDG_CONFIG_HOME:-$HOME/.config}/wireplumber/wireplumber.conf.d"
f="$d/90-bateria-bluetooth.conf"
case "$1" in
estado)
    apagado=false; nuestro=false
    [[ -e $f ]] && nuestro=true
    $nuestro || { cat "$d"/*.conf /etc/wireplumber/wireplumber.conf.d/*.conf 2>/dev/null | grep -v '^ *#' | grep -qE 'hfphsp-backend *= *"?none|bluez5\.roles *= *\[[^]]*\]' &&
        ! cat "$d"/*.conf 2>/dev/null | grep -v '^ *#' | grep -E 'bluez5\.roles' | grep -q hfp && apagado=true; }
    echo "{\"apagado\":$apagado,\"nuestro\":$nuestro}" ;;
encender)
    mkdir -p "$d"
    cat >"$f" <<'C'
# Escrito por Configuración > Bluetooth: el perfil de llamadas es por donde los audífonos dicen su batería.
# Va el último para mandar sobre los demás archivos. No se cambia solo al modo de llamada.
monitor.bluez.properties = {
  override.bluez5.roles = [ a2dp_sink a2dp_source hfp_ag hsp_ag ]
  bluez5.hfphsp-backend = "native"
}
wireplumber.settings = {
  bluetooth.autoswitch-to-headset-profile = false
}
C
    systemctl --user restart wireplumber ;;
apagar)
    rm -f "$f"
    systemctl --user restart wireplumber ;;
esac
