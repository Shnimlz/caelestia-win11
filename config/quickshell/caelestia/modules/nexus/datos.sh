#!/usr/bin/env bash
# Datos del sistema para Configuración, en JSON. Solo lee; nada de aquí cambia el equipo ni pide permisos.
# Uso: datos.sh equipo|discos|espacio|apps|arranque|usuarios|seguridad|fallos|actualizaciones|historial|hora|zonas|fuentes|red|camara|raton|cursores
export LC_ALL=C
hay() { command -v "$1" >/dev/null 2>&1; }
activo() { systemctl is-active --quiet "$1" 2>/dev/null && echo true || echo false; }

case "$1" in
equipo)
    cpu=$(awk -F': ' '/^model name/{print $2; exit}' /proc/cpuinfo)
    gpu=$(lspci 2>/dev/null | sed -nE 's/.*(VGA|3D|Display)[^:]*: //p' | sed -E 's/Advanced Micro Devices, Inc\. \[AMD\/ATI\]/AMD/; s/NVIDIA Corporation/NVIDIA/; s/Intel Corporation/Intel/; s/ \(rev .*//' | paste -sd'|')
    jq -n --arg cpu "$cpu" --arg gpu "$gpu" --arg nucleos "$(nproc)" --arg arq "$(uname -m)" \
        --argjson ram "$(awk '/^MemTotal/{print $2*1024}' /proc/meminfo)" \
        --argjson instalado "$(stat -c %W / 2>/dev/null || echo 0)" --arg hypr "$(hyprctl version -j 2>/dev/null | jq -r '.version // .tag // ""')" \
        '{cpu:$cpu,gpu:($gpu|split("|")),nucleos:$nucleos,arq:$arq,ram:$ram,instalado:$instalado,hypr:$hypr}' ;;
discos)
    df -B1 --output=source,fstype,size,used,avail,target 2>/dev/null | awk 'NR>1 && $1 ~ "^/dev/" && $2 !~ /squashfs|fuse/ && !v[$1]++' |
        while read -r src fs size used avail target; do
            dev=$(lsblk -ndo PKNAME "$src" 2>/dev/null)
            jq -n --arg src "$src" --arg fs "$fs" --argjson size "$size" --argjson used "$used" --argjson avail "$avail" --arg target "$target" \
                --arg modelo "$(lsblk -ndo MODEL "/dev/$dev" 2>/dev/null | xargs)" --arg giro "$(lsblk -ndo ROTA "/dev/$dev" 2>/dev/null | xargs)" \
                '{src:$src,fs:$fs,size:$size,used:$used,avail:$avail,target:$target,modelo:$modelo,hdd:($giro=="1")}'
        done | jq -s . ;;
espacio) # lento: recorre carpetas, con prioridad mínima
    mide() { [ -e "$2" ] && printf '%s\t%s\t%s\n' "$1" "$(timeout 60 nice -n 19 ionice -c3 du -xsb "$2" 2>/dev/null | cut -f1)" "$2"; }
    {
        hay expac && printf 'apps\t%s\t/usr\n' "$(expac '%m' | awk '{s+=$1} END {printf "%.0f", s}')"
        mide paquetes /var/cache/pacman/pkg
        mide temporales "${XDG_CACHE_HOME:-$HOME/.cache}"
        mide papelera "${XDG_DATA_HOME:-$HOME/.local/share}/Trash"
        for c in DOWNLOAD DOCUMENTS PICTURES VIDEOS MUSIC; do
            d=$(xdg-user-dir $c 2>/dev/null); [ "$d" != "$HOME" ] && [ "$d" != "$HOME/" ] && mide "$c" "$d"
        done
    } | jq -Rn '[inputs|split("\t")|{id:.[0],size:(.[1]|tonumber? // 0),ruta:.[2]}]' ;;
apps)
    t=$(mktemp); trap 'rm -f "$t"' EXIT
    find /usr/share/applications -maxdepth 1 -name '*.desktop' -print0 2>/dev/null | xargs -0 pacman -Qo 2>/dev/null |
        sed -nE 's#^.*/([^/]+)\.desktop is owned by ([^ ]+) .*#\1\t\2#p' > "$t"
    cut -f2 "$t" | sort -u | xargs expac --timefmt=%s '%n\t%m\t%l\t%v' 2>/dev/null |
        jq -Rn --rawfile m "$t" '([inputs|split("\t")|{key:.[0],value:{size:(.[1]|tonumber),fecha:(.[2]|tonumber),version:.[3]}}]|from_entries) as $p
            | [$m|split("\n")[]|select(. != "")|split("\t")|{key:.[0],value:({pkg:.[1]}+($p[.[1]] // {}))}]|from_entries' ;;
arranque)
    {
        for f in "${XDG_CONFIG_HOME:-$HOME/.config}"/autostart/*.desktop /etc/xdg/autostart/*.desktop; do
            [ -f "$f" ] || continue
            awk -F= -v f="$f" '/^\[/{s=$0} s=="[Desktop Entry]"{ if($1=="Name")n=$2; if($1=="Exec")e=substr($0,6); if($1=="Icon")i=$2; if($1=="Hidden")h=$2; if($1=="OnlyShowIn")o=$2 }
                END { printf "%s\t%s\t%s\t%s\t%s\t%s\n", f, n, e, i, h, o }' "$f"
        done
    } | jq -Rn --arg home "$HOME" --argjson activo "$(systemctl --user is-active --quiet xdg-desktop-autostart.target 2>/dev/null && echo true || echo false)" \
        '[inputs|split("\t")|{file:.[0],id:(.[0]|split("/")|last),name:.[1],exec:.[2],icon:.[3],on:(.[4]!="true"),solo:.[5],mio:(.[0]|startswith($home))}] | {activo:$activo, lista:(reduce .[] as $x ([]; if any(.[]; .id==$x.id) then . else .+[$x] end))}' ;;
usuarios)
    getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1"\t"$3"\t"$7}' |
        while IFS=$'\t' read -r u id sh; do printf '%s\t%s\t%s\t%s\n' "$u" "$id" "$sh" "$(id -nG "$u" 2>/dev/null)"; done |
        jq -Rn '[inputs|split("\t")|{user:.[0],uid:.[1],shell:.[2],admin:(.[3]|split(" ")|any(.=="wheel" or .=="sudo"))}]' ;;
seguridad)
    sb=null; f=$(compgen -G '/sys/firmware/efi/efivars/SecureBoot-*' | head -1)
    [ -n "$f" ] && sb=$([ "$(od -An -t u1 -j4 -N1 "$f" 2>/dev/null | xargs)" = 1 ] && echo true || echo false)
    fw=""; for s in ufw firewalld nftables; do [ "$(activo $s)" = true ] && fw=$s && break; done
    # ufw encendido pero que acepta todo lo que entra no protege de nada
    [ "$fw" = ufw ] && { ! grep -qs '^ENABLED=yes' /etc/ufw/ufw.conf || grep -qs '^DEFAULT_INPUT_POLICY="ACCEPT"' /etc/default/ufw; } && fw=""
    luks=$(lsblk -rno FSTYPE 2>/dev/null | grep -q crypto_LUKS && echo true || echo false)
    jq -n --argjson sb "$sb" --arg fw "$fw" --argjson ssh "$(activo sshd)" --argjson luks "$luks" --arg lsm "$(cat /sys/kernel/security/lsm 2>/dev/null)" \
        --arg lock "$(sed -nE 's/.*\[(.*)\].*/\1/p' /sys/kernel/security/lockdown 2>/dev/null)" --argjson tpm "$([ -e /dev/tpmrm0 ] && echo true || echo false)" \
        --argjson av "$(activo clamav-daemon)" \
        '{secureboot:$sb,firewall:$fw,ssh:$ssh,luks:$luks,lsm:($lsm|split(",")),lockdown:$lock,tpm:$tpm,antivirus:$av}' ;;
fallos)
    sis=$(systemctl --failed --no-legend --plain 2>/dev/null | awk '{print $1}' | jq -Rn '[inputs|select(.!="")]')
    usr=$(systemctl --user --failed --no-legend --plain 2>/dev/null | awk '{print $1}' | jq -Rn '[inputs|select(.!="")]')
    err=$(journalctl -b -p 3 -q --no-pager -o json --output-fields=SYSLOG_IDENTIFIER,_COMM 2>/dev/null | tail -3000 | jq -rs '[.[]|(.SYSLOG_IDENTIFIER // ._COMM // "?")]|group_by(.)|map({name:.[0],n:length})|sort_by(-.n)|.[0:6]' 2>/dev/null)
    jq -n --argjson s "${sis:-[]}" --argjson u "${usr:-[]}" --argjson e "${err:-[]}" '{sistema:$s,usuario:$u,errores:$e}' ;;
actualizaciones)
    err=""; a=""; b=""
    if hay checkupdates; then a=$(timeout 90 checkupdates 2>/dev/null); r=$?; [ $r -ne 0 ] && [ $r -ne 2 ] && err="No se pudo consultar los repositorios"; else err="Falta checkupdates (paquete pacman-contrib)"; fi
    for h in paru yay; do hay $h && { b=$(timeout 90 $h -Qua 2>/dev/null); break; }; done
    # De un paquete -git, paru recuerda el commit que compiló él: si llegó de otra forma, lo anuncia siempre como nuevo.
    # Lo que manda es el commit que lleva la versión instalada
    b=$(while read -r n v x u; do
        if [[ $u == latest-commit && $v =~ g([0-9a-f]{7,40})(-|$) ]]; then
            c=${BASH_REMATCH[1]}
            read -r url rama < <(awk -v p="[[$n]]" -F'"' '/^\[\[/{s=($0==p)} s&&/^url/{u=$2} s&&/^branch/{r=$2} END{print u, r}' "${XDG_STATE_HOME:-$HOME/.local/state}/paru/devel.toml" 2>/dev/null)
            [[ $url == https://* && $(GIT_TERMINAL_PROMPT=0 timeout 10 git ls-remote -- "$url" "${rama:-HEAD}" 2>/dev/null) == "$c"* ]] && continue
        fi
        [[ -n $n ]] && printf '%s %s %s %s\n' "$n" "$v" "$x" "$u"
    done <<<"$b")
    kernel=$([ -d "/usr/lib/modules/$(uname -r)" ] && echo false || echo true)
    { printf '%s\n' "$a" | sed 's/$/\trepo/'; printf '%s\n' "$b" | sed 's/$/\taur/'; } |
        jq -Rn --arg err "$err" --argjson kernel "$kernel" '{error:$err,reiniciar:$kernel,lista:[inputs|split("\t")|select(.[0]!="")|(.[0]|split(" ")) as $p|{name:$p[0],old:$p[1],new:$p[3],aur:(.[1]=="aur")}]}' ;;
reinicio) # y cuándo cambió por última vez lo que hay instalado
    jq -n --argjson r "$([ -d "/usr/lib/modules/$(uname -r)" ] && echo false || echo true)" --argjson c "$(stat -c %Y /var/lib/pacman/local 2>/dev/null || echo 0)" '{reiniciar:$r,cambio:$c}' ;;
historial)
    tail -n 6000 /var/log/pacman.log 2>/dev/null | sed -nE 's/^\[([^]]+)\] \[ALPM\] (upgraded|installed|removed|downgraded) ([^ ]+) \((.*)\)$/\1\t\2\t\3\t\4/p' | tail -n 400 |
        jq -Rn '[inputs|split("\t")|{fecha:.[0],tipo:.[1],name:.[2],version:.[3]}]|reverse' ;;
hora)
    timedatectl show 2>/dev/null | jq -Rn '[inputs|capture("^(?<k>[^=]+)=(?<v>.*)$")|{key:.k,value:.v}]|from_entries' ;;
zonas) timedatectl list-timezones 2>/dev/null | jq -Rn '[inputs]' ;;
fuentes) fc-list : family 2>/dev/null | sed 's/,.*//' | sort -u | jq -Rn '[inputs|select(.!="" and (startswith(".")|not))]' ;;
red)
    r=/etc/resolv.conf; [ -r /run/systemd/resolve/resolv.conf ] && r=/run/systemd/resolve/resolv.conf
    gestor=""; for g in NetworkManager systemd-networkd iwd dhcpcd connman; do [ "$(activo $g)" = true ] && gestor=$g && break; done
    ip -j addr 2>/dev/null | jq --arg gw "$(ip route show default 2>/dev/null | awk '{print $3; exit}')" --arg dns "$(awk '/^nameserver/{print $2}' "$r" 2>/dev/null | paste -sd' ')" \
        --arg def "$(ip route show default 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i=="dev"){print $(i+1); exit}}')" --arg gestor "$gestor" \
        '{gw:$gw,def:$def,gestor:$gestor,dns:($dns|split(" ")|map(select(.!=""))),lista:[.[]|select(.ifname!="lo")|{name:.ifname,estado:.operstate,mac:.address,mtu:.mtu,ip:[.addr_info[]?|select(.scope=="global")|"\(.local)/\(.prefixlen)"]}]}' ;;
camara)
    d=$(for v in /dev/video*; do [ -e "$v" ] && printf '%s\t%s\n' "$v" "$(cat /sys/class/video4linux/"${v##*/}"/name 2>/dev/null)"; done | jq -Rn '[inputs|split("\t")|{dev:.[0],name:.[1]}]')
    u=$(for p in /proc/[0-9]*; do [ -n "$(find "$p/fd" -lname '/dev/video*' -print -quit 2>/dev/null)" ] && cat "$p/comm"; done | sort -u | jq -Rn '[inputs]')
    jq -n --argjson d "${d:-[]}" --argjson u "${u:-[]}" '{camaras:$d,usan:$u}' ;;
cursores)
    for d in "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons; do
        for c in "$d"/*/cursors; do [ -d "$c" ] && basename "$(dirname "$c")"; done
    done | sort -u | jq -Rn '[inputs]' ;;
*) echo "orden desconocida: $1" >&2; exit 2 ;;
esac
