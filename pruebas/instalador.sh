#!/usr/bin/env bash
# Prueba el instalador en una carpeta personal inventada, con un paquete del shell de mentira.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d)
export HOME="$t/casa" CAELESTIA_PAQUETE="$t/paquete"
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
falla() { echo "FALLA: $1" >&2; exit 1; }
foto() { (cd "$HOME" && find . \( -path ./.local/share/caelestia-respaldos -o -path ./.local/share/caelestia \) -prune -o \( -type f -exec sha256sum {} \; -o -type l -printf '%p -> %l\n' \) | sort); }
mkdir -p "$HOME/.config/fish" "$HOME/dots/hypr" "$CAELESTIA_PAQUETE"/{modules/nuevo,services}
echo "import QtQuick" >"$CAELESTIA_PAQUETE/shell.qml"; echo a >"$CAELESTIA_PAQUETE/modules/nuevo/A.qml"; echo b >"$CAELESTIA_PAQUETE/services/B.qml"
echo "lo mío" >"$HOME/.config/fish/config.fish"
echo "mi hyprland" >"$HOME/dots/hypr/hyprland.lua"; echo "otro" >"$HOME/dots/hypr/mio.lua"
ln -s "$HOME/dots/hypr" "$HOME/.config/hypr" # como quien lleva sus dots con enlaces
ln -s "$HOME/dots/starship" "$HOME/.config/starship.toml"
foto >"$t/antes"

"$repo/instalar.sh" --simular >"$t/simula" </dev/null
[[ $(foto) == "$(cat "$t/antes")" ]] || falla "--simular ha cambiado algo"

"$repo/instalar.sh" >"$t/1" </dev/null
S="$HOME/.config/quickshell/caelestia"
[[ -f $S/shell.qml && -L $S/services/B.qml && -e $S/modules/nuevo/A.qml ]] || falla "el shell no quedó montado"
grep -q '\$HOME' "$S/shell.qml" && falla "queda \$HOME sin resolver en shell.qml"
[[ $(cat "$HOME/dots/hypr/hyprland.lua") == "mi hyprland" ]] || falla "se tocó la carpeta a la que apuntaba un enlace"
[[ -d $HOME/.config/hypr && ! -L $HOME/.config/hypr && $(cat "$HOME/.config/hypr/mio.lua") == otro ]] || falla "se perdió lo que había detrás del enlace"
[[ -e $HOME/.config/wireplumber || -e $HOME/.local/bin/vigila-nvme || -e $HOME/.config/caelestia/hypr-equipo.lua ]] && falla "se instaló lo de mi equipo sin pedirlo"
[[ -e $S/idiomas/en.xml && -e $HOME/.local/share/caelestia/win11/version.json ]] || falla "faltan el inglés o la versión"
[[ -e $HOME/.local/share/caelestia/idiomas ]] && falla "se instaló un idioma sin pedirlo"
(cd "$HOME" && sha256sum --quiet -c .local/share/caelestia/win11/manifiesto) || falla "el manifiesto no cuadra"

# Actualizar: respeta tus ajustes, quita lo que ya no viene y lo guarda
sleep 1
echo '{"mio":1}' >"$HOME/.config/caelestia/shell.json"
echo viejo >"$S/modules/Viejo.qml"; (cd "$HOME" && sha256sum .config/quickshell/caelestia/modules/Viejo.qml >>.local/share/caelestia/win11/manifiesto)
echo .config/quickshell/caelestia/modules/Viejo.qml >>"$(ls -d "$HOME"/.local/share/caelestia-respaldos/* | head -1)/.nuevos" # como si lo trajera la versión anterior
echo "// tocado" >>"$S/modules/nexus/Nexus.qml"
mkdir -p "$HOME/.local/share/caelestia/idiomas"; echo '{}' >"$HOME/.local/share/caelestia/idiomas/es.json" # el formato de antes
echo '{"version":"vieja"}' >"$HOME/.local/share/caelestia/win11/version.json"
copia=$("$repo/instalar.sh" --shell --actualizar </dev/null | tail -1)
[[ -d $copia ]] || falla "--actualizar no escribió la copia"
[[ -e $HOME/.local/share/caelestia/idiomas/es.xml && ! -e $HOME/.local/share/caelestia/idiomas/es.json ]] || falla "no se pasó el idioma instalado al formato nuevo"
[[ -e $S/modules/Viejo.qml ]] && falla "no se quitó lo que ya no viene"
[[ -e $copia/.config/quickshell/caelestia/modules/Viejo.qml ]] || falla "lo quitado no está en la copia"
grep -q tocado "$S/modules/nexus/Nexus.qml" && falla "no se actualizó un archivo tocado"
[[ $(cat "$HOME/.config/caelestia/shell.json") == '{"mio":1}' ]] || falla "se pisaron los ajustes"
"$repo/instalar.sh" --volver "$copia" >/dev/null
[[ $(jq -r .version "$HOME/.local/share/caelestia/win11/version.json") == vieja ]] || falla "--volver dejó apuntada la versión nueva"
grep -q tocado "$S/modules/nexus/Nexus.qml" || falla "--volver no restauró"

# Lo del equipo, solo si se pide
sleep 1
"$repo/instalar.sh" --mi-equipo >/dev/null </dev/null
[[ -e $HOME/.config/caelestia/hypr-equipo.lua ]] || falla "--mi-equipo no instaló lo suyo"

"$HOME/.local/share/caelestia/win11/desinstalar.sh" --si >"$t/quita"
foto >"$t/despues"
diff "$t/antes" "$t/despues" >"$t/dif" || falla "al desinstalar no quedó como estaba: $(head -20 "$t/dif")"

# sincronizar.sh con una ruta mala no toca el repo
suma() { find "$repo/config" "$repo/local" -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum; }
antes=$(suma)
"$repo/sincronizar.sh" /no/existe 2>/dev/null && falla "sincronizar.sh aceptó una carpeta que no existe"
"$repo/sincronizar.sh" "$t" 2>/dev/null && falla "sincronizar.sh aceptó una carpeta cualquiera"
[[ $(suma) == "$antes" ]] || falla "sincronizar.sh tocó el repo"
find "$t" -depth -delete
echo "Instalador: todo bien"
