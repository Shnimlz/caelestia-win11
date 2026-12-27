#!/usr/bin/env bash
# Compila la versión del shell para la que están hechos los dots (pruebas/shell.txt) y lo que necesita del AUR.
#   pruebas/compila.sh <carpeta>     la deja ahí con su árbol de carpetas, sin instalar nada
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
raiz=$(realpath -m "${1:?falta la carpeta de destino}")
commit=$(sed -E 's/.*\.g//' "$repo/pruebas/shell.txt")
obra=$(mktemp -d); cd "$obra"
export CMAKE_PREFIX_PATH="$raiz/usr" PKG_CONFIG_PATH="$raiz/usr/lib/pkgconfig" LIBRARY_PATH="$raiz/usr/lib" CPLUS_INCLUDE_PATH="$raiz/usr/include" LD_LIBRARY_PATH="$raiz/usr/lib"
cm() { cmake -S "$1" -B "$1/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$2" -DDISTRIBUTOR=pruebas "${@:3}" >/dev/null; cmake --build "$1/build" | tail -2; DESTDIR="$raiz" cmake --install "$1/build" >/dev/null; }

git clone -q https://github.com/soramanew/m3shapes m3shapes && git -C m3shapes checkout -q 8a6fe89 && cm m3shapes /
git clone -q --depth 1 https://aur.archlinux.org/libcava.git aur-cava
(cd aur-cava && useradd -m obrero 2>/dev/null; chown -R obrero "$obra/aur-cava"; chmod 755 "$obra"; su obrero -c "cd '$obra/aur-cava' && makepkg --nodeps --noconfirm >makepkg.log 2>&1" || { tail -30 makepkg.log; exit 1; }; for p in *.pkg.tar.zst; do [[ $p == *debug* ]] || bsdtar -xf "$p" -C "$raiz" usr; done)
sed -i "s#^prefix=/usr#prefix=$raiz/usr#" "$raiz"/usr/lib/pkgconfig/*.pc
curl -fsSL https://github.com/caelestia-dots/lib/releases/download/v0.1.0/caelestia-lib-v0.1.0.tar.gz | tar -xz
cm caelestia-lib-v0.1.0 /usr -DVERSION=0.1.0 -DGIT_REVISION="$(cat caelestia-lib-v0.1.0/REVISION)"
git clone -q https://github.com/deeadly137/caelestia-plugins shell && git -C shell checkout -q "$commit" && cm shell /
sed -i "s#^prefix=$raiz/usr#prefix=/usr#" "$raiz"/usr/lib/pkgconfig/*.pc
ls "$raiz/etc/xdg/quickshell/caelestia"
