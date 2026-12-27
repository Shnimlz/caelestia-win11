#!/usr/bin/env bash
# Datos que el administrador de tareas pide de vez en cuando, en JSON. Solo lee.
# Uso: datos.sh servicios|usuarios|inicio|propiedades <pid>
export LC_ALL=C
case "$1" in
servicios)
    lista() { # ámbito, argumentos de systemctl
        local a=$1; shift
        systemctl "$@" show '*.service' --all -p Id,MainPID,Description,ActiveState,SubState,UnitFileState,LoadState 2>/dev/null |
            awk -v a="$a" 'BEGIN{RS="";FS="\n";OFS="\t"} {delete v; for(i=1;i<=NF;i++){p=index($i,"="); v[substr($i,1,p-1)]=substr($i,p+1)}
                if(v["LoadState"]!="not-found") print a,v["Id"],v["MainPID"],v["Description"],v["ActiveState"],v["SubState"],v["UnitFileState"]}'
    }
    { lista sistema; lista usuario --user; } |
        jq -Rn '[inputs|split("\t")|{a:.[0],id:(.[1]|rtrimstr(".service")),pid:(.[2]|tonumber? // 0),d:.[3],e:.[4],s:.[5],f:.[6]}]' ;;
usuarios)
    loginctl list-sessions --no-legend 2>/dev/null | awk '{print $1}' | while read -r s; do
        loginctl show-session "$s" -p Id -p Name -p User -p Type -p Class -p State -p Remote -p Seat --value 2>/dev/null | paste -sd'\t'
    done | jq -Rn '[inputs|split("\t")|select(length>=8)]' ;;
inicio)
    # «Startup finished in 12.3s (firmware) + 4.1s (loader) + …»
    systemd-analyze time 2>/dev/null | grep -oE '[0-9a-z. ]+ \((firmware|loader|kernel|initrd|userspace)\)' | sed 's/^ *in *//;s/^ *//;s/[()]//g' |
        awk '{k=$NF; t=0; for(i=1;i<NF;i++){if($i~/min$/)t+=60*$i; else if($i~/ms$/)t+=$i/1000; else if($i~/s$/)t+=$i} print k"\t"t}' |
        jq -Rn '[inputs|split("\t")|{key:.[0],value:(.[1]|tonumber)}]|from_entries' ;;
propiedades)
    p=$2; exe=$(readlink "/proc/$p/exe" 2>/dev/null)
    unidad=$(sed -nE 's#.*/([^/]+\.(service|scope))$#\1#p' "/proc/$p/cgroup" 2>/dev/null | tail -1)
    jq -n --arg exe "$exe" --arg cmd "$(tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null)" --arg cwd "$(readlink "/proc/$p/cwd" 2>/dev/null)" \
        --arg pkg "$([ -n "$exe" ] && pacman -Qo "$exe" 2>/dev/null | sed -E 's/.* is owned by //')" --arg unidad "$unidad" \
        --argjson size "$(stat -Lc %s "/proc/$p/exe" 2>/dev/null || echo 0)" --argjson inicio "$(($(date +%s) - $(ps -o etimes= -p "$p" 2>/dev/null || echo 0)))" \
        --arg padre "$(ps -o ppid= -p "$p" 2>/dev/null | xargs)" --argjson cpus "$(taskset -c -p "$p" 2>/dev/null | sed 's/.*: //' | jq -R .)" \
        '{exe:$exe,cmd:$cmd,cwd:$cwd,pkg:$pkg,unidad:$unidad,size:$size,inicio:$inicio,padre:$padre,cpus:$cpus}' ;;
*) echo "orden desconocida: $1" >&2; exit 2 ;;
esac
