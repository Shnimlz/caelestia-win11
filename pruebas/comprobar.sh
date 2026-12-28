#!/usr/bin/env bash
# Comprobaciones que no necesitan arrancar nada: sintaxis, idiomas, datos privados e instalador.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
mal=0
paso() { local n=$1; shift; if s=$("$@" 2>&1); then echo "bien  $n"; else echo "MAL   $n"; echo "$s" | head -${LINEAS:-25}; mal=1; fi; }
guiones() { local f l; git ls-files -co --exclude-standard | while IFS= read -r f; do l=""; [[ -f $f ]] && { IFS= read -r l <"$f"; } 2>/dev/null; [[ $l =~ ^\#!.*[/\ ](ba)?sh$ ]] && echo "$f"; done; }
sintaxis_sh() { local r=0 f; while IFS= read -r f; do bash -n "$f" || r=1; done < <(guiones); return $r; }
cuidado_sh() { guiones | tr '\n' '\0' | xargs -0 shellcheck -S warning -e SC2034,SC2088,SC2154; }
sintaxis_py() { git ls-files -co --exclude-standard '*.py' | python3 -I -c 'import sys,ast
for f in sys.stdin.read().split("\n"):
    if f: ast.parse(open(f).read(), f)'; }
sintaxis_lua() { local l r=0; l=$(command -v luac || command -v luac5.4); while IFS= read -r f; do "$l" -p "$f" || r=1; done < <(git ls-files -co --exclude-standard '*.lua'); return $r; }
# Usar una función local antes de definirla no es un error de sintaxis: falla en marcha, con un nombre global que no existe
nombres_lua() { local l m; l=$(command -v luac || command -v luac5.4); m=$(git ls-files -co --exclude-standard '*.lua' | while IFS= read -r f; do "$l" -l -p "$f" | grep -oE '_ENV "[^"]+"' | sort -u | grep -vE '"(hl|require|ipairs|pairs|next|math|type|table|string|io|os|error|tostring|tonumber|pcall|select|package|rawget|setmetatable|print)"' | sed "s|^|$f: |"; done); [[ -z $m ]] || { echo "$m"; return 1; }; }
sintaxis_json() { local r=0; while IFS= read -r f; do jq empty "$f" || { echo "$f"; r=1; }; done < <(git ls-files -co --exclude-standard '*.json'); return $r; }
sin_terminal() { ! grep -rnE 'apps\.terminal, *"-e"' config/quickshell/caelestia/modules/{nexus,win11,taskmgr}; }
sesion_qml() {
    local f
    while IFS= read -r f; do
        grep -qx 'import Caelestia.Services' "$f" || { echo "Falta importar SessionManager en $f"; return 1; }
    done < <(grep -rl --include='*.qml' 'SessionManager\.exec(' config/quickshell/caelestia)
}
paso "sintaxis de bash" sintaxis_sh
command -v shellcheck >/dev/null && paso "shellcheck" cuidado_sh
paso "sintaxis de Python" sintaxis_py
paso "sintaxis de Lua" sintaxis_lua
paso "nombres sin definir en Lua" nombres_lua
paso "JSON" sintaxis_json
paso "paquetes de idioma" python3 -I pruebas/idiomas.py
paso "memoria del mouse" python3 -I -B pruebas/raton.py
paso "actualizaciones -git de verdad" pruebas/actualizaciones.sh
paso "nada abre una terminal" sin_terminal
paso "acciones de sesión sin apagar el equipo" sesion_qml
paso "sin claves ni datos privados" ./revisar.sh
paso "instalar, reinstalar, volver y desinstalar" pruebas/instalador.sh
exit $mal
