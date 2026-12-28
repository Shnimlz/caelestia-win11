#!/usr/bin/env bash
# Barras de título con — ☐ ✕ para las ventanas que no traen la suya. Las dibuja hyprbars, el complemento oficial de
# Hyprland, que solo vale para la versión exacta con la que se compila: aquí se compila para la que está en marcha
# (unos 30 s, una vez por versión) y se carga. Si algo falla, ventanas.lua usa la barra de grupo, sin botones.
set -uo pipefail
d="${XDG_DATA_HOME:-$HOME/.local/share}/caelestia/hyprbars"
abi=$(hyprctl version | sed -n 's/^Version ABI string: //p')
[[ $abi =~ ^([0-9a-f]{40})_[a-z0-9_.]+$ ]] || exit 1
commit=${BASH_REMATCH[1]} so=$d/$abi.so
[[ $(hyprctl plugin list) == *'Plugin hyprbars '* ]] && exit 0
mkdir -p "$d"; exec 9>"$d/.candado"; flock -n 9 || exit 0

# Un complemento corre dentro de Hyprland: si la última vez la sesión no sobrevivió a cargarlo, no se repite
[[ -e $so.probando ]] && { echo "La última vez que se cargó, la sesión se cerró: $so" >&2; exit 4; }

# Tampoco se vuelve a compilar en cada recarga lo que hoy no se ha podido
[[ -n $(find "$so.fallo" -mmin -1440 2>/dev/null) ]] && exit 8

if [[ ! -e $so ]]; then
    for x in make g++ curl pkg-config patch; do command -v $x >/dev/null || { echo "Falta $x" >&2; exit 2; }; done
    # Hyprland recién actualizado y sin reiniciar la sesión: las cabeceras ya son de la nueva
    grep -q "$commit" /usr/include/hyprland/src/version.h || { echo "Hyprland se ha actualizado: hace falta volver a iniciar sesión" >&2; exit 5; }
    t=$(mktemp -d); trap 'find "${t:?}" -depth -delete' EXIT
    repo=hyprwm/hyprland-plugins
    pin=$(curl -fsSL -m 20 "https://raw.githubusercontent.com/$repo/main/hyprpm.toml" | sed -nE "s/^ *\[\"$commit\", *\"([0-9a-f]{40})\"\].*/\1/p" | tail -1)
    [[ -n $pin ]] || { touch "$so.fallo"; echo "hyprbars todavía no tiene versión para este Hyprland" >&2; exit 6; }
    curl -fsSL -m 120 "https://codeload.github.com/$repo/tar.gz/$pin" | tar -xz -C "$t" --strip-components=1 || exit 7
    cp -R "$t/hyprbars" "$t/original"
    patch -s -p1 -d "$t" <"$(dirname "$(readlink -f "$0")")/barras.patch" >/dev/null || cp -R "$t/original/." "$t/hyprbars"
    compila() { nice make -C "$t/hyprbars" all >"$d/compilar.log" 2>&1; }
    # Si el parche ya no encaja en una versión nueva, sin él: se pierden el acople y los botones propios de las apps
    compila || { cp -R "$t/original/." "$t/hyprbars"; compila; } ||
        { touch "$so.fallo"; echo "No se pudo compilar: $d/compilar.log" >&2; exit 8; }
    find "$d" -name '*.so*' -delete
    mv "$t/hyprbars/hyprbars.so" "$so"
fi
touch "$so.probando"
r=$(hyprctl plugin load "$so")
sleep 5; hyprctl version >/dev/null 2>&1 && unlink "$so.probando"
[[ $r == *ok* ]]
