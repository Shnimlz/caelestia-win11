import QtQuick
import QtQuick.Layouts
import Caelestia.Plugins
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Opciones avanzadas"

    PageColumn {
        page: root

        ToggleRow {
            icon: "extension"
            text: "Actualizar las extensiones del shell automáticamente"
            subtext: "Solo las que se instalaron desde esta ventana"
            checked: Plugins.autoUpdate
            onToggled: Plugins.autoUpdate = checked
        }

        SectionHeader {
            text: "Mantenimiento"
        }

        Task {
            icon: "speed"
            label: "Elegir los servidores más rápidos"
            subtext: "Mide los espejos de Arch y CachyOS y los ordena"
            action: "Medir"
            command: "if command -v cachyos-rate-mirrors >/dev/null; then sudo cachyos-rate-mirrors; else echo 'Hace falta cachyos-rate-mirrors'; fi"
        }
        Task {
            icon: "cleaning_services"
            label: "Quitar paquetes huérfanos"
            subtext: "Dependencias que ya no usa nadie. Verás la lista antes de confirmar."
            action: "Revisar"
            command: "o=$(pacman -Qdtq); if [ -n \"$o\" ]; then sudo pacman -Rns $o; else echo 'No hay paquetes huérfanos.'; fi"
        }
        Task {
            icon: "difference"
            label: "Archivos de configuración nuevos"
            subtext: "Compara los .pacnew que dejan las actualizaciones"
            action: "Buscar"
            command: "if [ -z \"$(pacdiff -o)\" ]; then echo 'No hay archivos .pacnew pendientes.'; else pacdiff -o; echo; echo 'Para revisarlos uno a uno: sudo pacdiff'; fi"
        }
        Task {
            icon: "developer_board"
            label: "Actualizaciones de firmware"
            subtext: "BIOS y dispositivos compatibles, con fwupd"
            action: "Buscar"
            command: "if command -v fwupdmgr >/dev/null; then fwupdmgr refresh; fwupdmgr get-updates; else echo 'Hace falta fwupd'; fi"
        }
    }

    component Task: Card {
        id: task

        property string action
        property string command

        TextButton {
            type: TextButton.Tonal
            text: task.action
            onClicked: Terminal.run(task.command, task.label)
        }
    }
}
