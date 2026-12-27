#!/usr/bin/env bash
# Quita estos dots y deja lo que tenías antes, deshaciendo sus copias de la más nueva a la más antigua.
# No borra nada: lo que se quita queda dentro de esas mismas copias, en .quitados.
#   desinstalar.sh             pregunta y lo hace
#   desinstalar.sh --simular   dice qué copias usaría
# Los paquetes y las aplicaciones no se tocan: se quitan desde Configuración o con pacman.
set -euo pipefail
aqui=$(cd "$(dirname "$0")" && pwd)
datos="$HOME/.local/share/caelestia/win11"
propio="$HOME/.config/quickshell/caelestia"
[[ $EUID -eq 0 ]] && { echo "Ejecútalo con tu usuario, no como root." >&2; exit 1; }

copias=()
while IFS= read -r c; do [[ -e $c/.instalador ]] && copias+=("$c"); done < <(find "$HOME/.local/share/caelestia-respaldos" -maxdepth 1 -name '*-antes-de-instalar' 2>/dev/null | sort -r)
((${#copias[@]})) || { echo "No hay ninguna copia hecha por el instalador, así que no se sabe qué tenías antes. No se ha tocado nada." >&2; exit 1; }
echo "Se desharán estas instalaciones, por orden:"
printf '  %s\n' "${copias[@]/#$HOME/\~}"
[[ ${1:-} == --simular ]] && exit 0
if [[ ${1:-} != --si ]]; then
    read -rp "Lo que hayas cambiado después en esos archivos pasa a .quitados. ¿Seguir? [s/N] " r
    [[ $r == [sSyY]* ]] || exit 1
fi
[[ -x $propio/modules/nexus/selector.py ]] && "$propio/modules/nexus/selector.py" desactivar >/dev/null 2>&1 || true
[[ -x $propio/modules/nexus/exe.py ]] && "$propio/modules/nexus/exe.py" desactivar >/dev/null 2>&1 || true
for c in "${copias[@]}"; do "$aqui/instalar.sh" --volver "$c" >/dev/null; done

# Si solo quedan enlaces al paquete, tampoco estaban antes
if [[ -d $propio && -z $(find "$propio" -type f -print -quit) ]]; then
    find "$propio" -type l -print0 | while IFS= read -r -d '' l; do unlink "$l"; done
    find "$propio" -depth -type d -empty -exec rmdir {} \;
fi
mkdir -p "${copias[-1]}/.quitados"
mv -- "$datos" "${copias[-1]}/.quitados/win11"
echo "Hecho. Reinicia el shell:  caelestia shell restart -d"
