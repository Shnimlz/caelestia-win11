import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Plugins
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Opciones avanzadas"

    Process {
        id: orphans

        function reload(): void {
            running = true;
        }

        command: [Paquetes.script, "huerfanos"]
        stdout: StdioCollector {
            onStreamFinished: {
                ask.list = JSON.parse(text).lista;
                ask.open = true;
            }
        }
    }

    ContentDialog {
        id: ask

        property var list: []

        title: list.length === 0 ? "No hay paquetes huérfanos" : list.length === 1 ? "¿Quitar 1 paquete huérfano?" : `¿Quitar ${list.length} paquetes huérfanos?`
        message: list.length === 0 ? "Todas las dependencias instaladas las usa alguien." : `${list.map(p => p.name).join(", ")}.\n\nSe liberarán ${Medidas.bytes(list.reduce((a, p) => a + p.size, 0))}.`
        acceptLabel: list.length > 0 ? "Quitar" : ""
        cancelLabel: list.length > 0 ? "Cancelar" : "Cerrar"
        accentCancel: true
        onAccepted: Paquetes.start("huerfanos")
    }

    PageColumn {
        page: root

        ToggleRow {
            icon: "extension"
            text: "Actualizar las extensiones del shell automáticamente"
            subtext: "Solo las que se instalaron desde esta ventana"
            checked: Plugins.autoUpdate
            onToggled: Plugins.autoUpdate = checked
        }

        TransactionCard {
            Layout.topMargin: 16
            kinds: ["huerfanos", "espejos"]
        }

        SectionHeader {
            text: "Mantenimiento"
        }

        Task {
            icon: "speed"
            label: "Elegir los servidores más rápidos"
            subtext: "Mide los espejos de Arch y CachyOS y los ordena"
            action: "Medir"
            onRun: Paquetes.start("espejos")
        }
        Task {
            icon: "cleaning_services"
            label: "Quitar paquetes huérfanos"
            subtext: "Dependencias que ya no usa nadie. Verás la lista antes de confirmar."
            action: "Revisar"
            onRun: orphans.reload()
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

        signal run

        TextButton {
            type: TextButton.Tonal
            disabled: Paquetes.running
            text: task.action
            onClicked: task.command ? Terminal.run(task.command, task.label) : task.run()
        }
    }
}
