#!/usr/bin/env bash
# Removes these dots and brings back what you had, undoing their backups from newest to oldest.
# Nothing is deleted: whatever is removed stays inside those same backups, in .quitados.
#   desinstalar.sh             asks and does it
#   desinstalar.sh --simular   says which backups it would use
# Packages and apps are not touched: remove them from Settings or with pacman.
set -euo pipefail
aqui=$(cd "$(dirname "$0")" && pwd)
datos="$HOME/.local/share/caelestia/win11"
propio="$HOME/.config/quickshell/caelestia"
[[ $EUID -eq 0 ]] && { echo "Run it as your user, not as root." >&2; exit 1; }

copias=()
while IFS= read -r c; do [[ -e $c/.instalador ]] && copias+=("$c"); done < <(find "$HOME/.local/share/caelestia-respaldos" -maxdepth 1 -name '*-antes-de-instalar' 2>/dev/null | sort -r)
((${#copias[@]})) || { echo "There is no backup made by the installer, so what you had before is unknown. Nothing was changed." >&2; exit 1; }
echo "These installations will be undone, in order:"
printf '  %s\n' "${copias[@]/#$HOME/\~}"
[[ ${1:-} == --simular ]] && exit 0
if [[ ${1:-} != --si ]]; then
    read -rp "Anything you changed in those files since then goes to .quitados. Continue? [y/N] " r
    [[ $r == [sSyY]* ]] || exit 1
fi
[[ -x $propio/modules/nexus/selector.py ]] && "$propio/modules/nexus/selector.py" desactivar >/dev/null 2>&1 || true
[[ -x $propio/modules/nexus/exe.py ]] && "$propio/modules/nexus/exe.py" desactivar >/dev/null 2>&1 || true
# Los botones que el modo Windows añade a las apps con barra propia
[[ $(gsettings get org.gnome.desktop.wm.preferences button-layout 2>/dev/null) != "'appmenu:minimize,maximize,close'" ]] ||
    gsettings reset org.gnome.desktop.wm.preferences button-layout 2>/dev/null || true
for c in "${copias[@]}"; do "$aqui/instalar.sh" --volver "$c" >/dev/null; done

# Si solo quedan enlaces al paquete, tampoco estaban antes
if [[ -d $propio && -z $(find "$propio" -type f -print -quit) ]]; then
    find "$propio" -type l -print0 | while IFS= read -r -d '' l; do unlink "$l"; done
    find "$propio" -depth -type d -empty -exec rmdir {} \;
fi
mkdir -p "${copias[-1]}/.quitados"
mv -- "$datos" "${copias[-1]}/.quitados/win11"
[[ ! -d ${datos%/*}/hyprbars ]] || mv -- "${datos%/*}/hyprbars" "${copias[-1]}/.quitados/hyprbars"
echo "Done. Restart the shell:  caelestia shell restart -d"
