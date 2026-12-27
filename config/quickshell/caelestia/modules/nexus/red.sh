#!/usr/bin/env bash
# Cambios de red que hace Configuración. Se ejecuta como root (pkexec) y no acepta más que estas órdenes:
#   red.sh aplicar <interfaz> <auto|manual> <ip/prefijo> <puerta> <dns separados por comas o «auto»> <no|oportunista|si>
#   red.sh enlace <interfaz> <up|down>
#   red.sh reiniciar | vaciar-dns
# Si al aplicar unos datos se pierde la conexión que había, se vuelve a los anteriores (salida 3).
set -u
PATH=/usr/bin
que=${1:-}; i=${2:-}
[[ $EUID -eq 0 ]] || { echo "hace falta ser root" >&2; exit 1; }
activo() { systemctl is-active --quiet "$1"; }
valida_i() { [[ $i =~ ^[A-Za-z0-9_.:-]{1,15}$ && -e /sys/class/net/$i ]] || { echo "interfaz no válida" >&2; exit 2; }; }
ip4='([0-9]{1,3}\.){3}[0-9]{1,3}'
hay_puerta() { local g; g=$(ip route show default dev "$i" | awk '{print $3; exit}'); [[ -n $g ]] && ping -n -c1 -W1 "$g" >/dev/null 2>&1; }

case "$que" in
aplicar)
    valida_i
    modo=$3 dir=$4 puerta=$5 dns=$6 dot=$7
    [[ $modo == auto || ($modo == manual && $dir =~ ^$ip4/([0-9]|[12][0-9]|3[0-2])$ && ($puerta == "" || $puerta =~ ^$ip4$)) ]] || { echo "dirección no válida" >&2; exit 2; }
    [[ $dns == auto || $dns =~ ^[0-9A-Fa-f:.,#A-Za-z-]+$ ]] || { echo "DNS no válido" >&2; exit 2; }
    case $dot in no) t=no ;; oportunista) t=opportunistic ;; si) t=yes ;; *) exit 2 ;; esac
    antes=0; hay_puerta && antes=1

    if activo NetworkManager; then
        c=$(nmcli -g GENERAL.CONNECTION device show "$i") || exit 1
        viejo=$(nmcli -g ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns,ipv4.ignore-auto-dns connection show "$c")
        pon() { nmcli connection modify "$c" ipv4.method "$1" ipv4.addresses "$2" ipv4.gateway "$3" ipv4.dns "$4" ipv4.ignore-auto-dns "$5" && nmcli connection up "$c" >/dev/null; }
        [[ $dns == auto ]] && d="" n=no || d=${dns//,/ } n=yes
        if [[ $modo == auto ]]; then pon auto "" "" "$d" $n; else pon manual "$dir" "$puerta" "$d" $n; fi
        deshacer() { mapfile -t v <<<"$viejo"; pon "${v[0]}" "${v[1]}" "${v[2]}" "${v[3]}" "${v[4]}"; }
    elif activo systemd-networkd; then
        f=$(networkctl status "$i" --json=short --no-pager | sed -nE 's/.*"NetworkFile":"([^"]+)".*/\1/p')
        [[ -n $f ]] || { echo "networkd no lleva $i" >&2; exit 1; }
        d="/etc/systemd/network/$(basename "$f").d"; conf="$d/90-configuracion.conf"
        viejo=$(cat "$conf" 2>/dev/null)
        recarga() { networkctl reload && networkctl reconfigure "$i"; }
        if [[ $modo == auto && $dns == auto && $t == no ]]; then
            rm -f "$conf"; rmdir "$d" 2>/dev/null
        else
            mkdir -p "$d"
            {
                echo "# Escrito por Configuración > Red e Internet. Bórralo para volver a lo automático."
                echo "[Network]"
                if [[ $modo == manual ]]; then
                    echo "DHCP=ipv6"; echo "Address=$dir"; [[ -n $puerta ]] && echo "Gateway=$puerta"
                fi
                if [[ $dns != auto ]]; then
                    echo "DNS="; for s in ${dns//,/ }; do echo "DNS=$s"; done; echo "Domains=~."
                fi
                [[ $t != no ]] && echo "DNSOverTLS=$t"
                [[ $dns != auto && $modo == auto ]] && printf '\n[DHCPv4]\nUseDNS=no\n\n[DHCPv6]\nUseDNS=no\n\n[IPv6AcceptRA]\nUseDNS=no\n'
            } >"$conf"
            chmod 644 "$conf"
        fi
        recarga
        deshacer() { if [[ -n $viejo ]]; then mkdir -p "$d"; printf '%s\n' "$viejo" >"$conf"; else rm -f "$conf"; rmdir "$d" 2>/dev/null; fi; recarga; }
    else
        echo "ningún gestor de red compatible" >&2; exit 4
    fi

    # Sin conexión de antes no hay con qué comparar: se deja puesto
    ((antes)) || exit 0
    for _ in {1..14}; do sleep 1; hay_puerta && getent ahosts archlinux.org >/dev/null 2>&1 && exit 0; done
    deshacer
    exit 3 ;;
enlace)
    valida_i
    [[ $3 == up || $3 == down ]] || exit 2
    if activo NetworkManager; then nmcli device "$([[ $3 == up ]] && echo connect || echo disconnect)" "$i" >/dev/null
    elif activo systemd-networkd; then networkctl "$3" "$i"
    else ip link set "$i" "$3"; fi ;;
reiniciar)
    for s in NetworkManager systemd-networkd iwd systemd-resolved; do activo $s && systemctl restart $s; done; true ;;
vaciar-dns) resolvectl flush-caches ;;
*) echo "orden desconocida" >&2; exit 2 ;;
esac
