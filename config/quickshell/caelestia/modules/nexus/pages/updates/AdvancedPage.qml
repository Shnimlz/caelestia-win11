import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Plugins
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Opciones avanzadas")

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

        title: list.length === 0 ? L10n.t("No hay paquetes huérfanos") : list.length === 1 ? L10n.t("¿Quitar 1 paquete huérfano?") : L10n.t("¿Quitar %1 paquetes huérfanos?").arg(list.length)
        message: list.length === 0 ? L10n.t("Todas las dependencias instaladas las usa alguien.") : L10n.t("%1.\n\nSe liberarán %2.").arg(list.map(p => p.name).join(", ")).arg(Medidas.bytes(list.reduce((a, p) => a + p.size, 0)))
        acceptLabel: list.length > 0 ? L10n.t("Quitar") : ""
        cancelLabel: list.length > 0 ? L10n.t("Cancelar") : L10n.t("Cerrar")
        accentCancel: true
        onAccepted: Paquetes.start("huerfanos")
    }

    PageColumn {
        page: root

        ToggleRow {
            icon: "extension"
            text: L10n.t("Actualizar las extensiones del shell automáticamente")
            subtext: L10n.t("Solo las que se instalaron desde esta ventana")
            checked: Plugins.autoUpdate
            onToggled: Plugins.autoUpdate = checked
        }

        TransactionCard {
            Layout.topMargin: 16
            kinds: ["huerfanos", "espejos"]
        }

        SectionHeader {
            text: L10n.t("Mantenimiento")
        }

        Task {
            icon: "speed"
            label: L10n.t("Elegir los servidores más rápidos")
            subtext: L10n.t("Mide los espejos de Arch y CachyOS y los ordena")
            action: L10n.t("Medir")
            onRun: Paquetes.start("espejos")
        }
        Task {
            icon: "cleaning_services"
            label: L10n.t("Quitar paquetes huérfanos")
            subtext: L10n.t("Dependencias que ya no usa nadie. Verás la lista antes de confirmar.")
            action: L10n.t("Revisar")
            onRun: orphans.reload()
        }
        NavRow {
            icon: "difference"
            text: L10n.t("Archivos de configuración nuevos")
            subtext: L10n.t("Compara los .pacnew que dejan las actualizaciones y elige con cuál quedarte")
            onClicked: root.nState.openSubPage("act.pacnew")
        }
        NavRow {
            icon: "developer_board"
            text: L10n.t("Actualizaciones de firmware")
            subtext: L10n.t("BIOS y dispositivos compatibles, con fwupd")
            onClicked: root.nState.openSubPage("act.firmware")
        }

        SectionHeader {
            text: L10n.t("Recuperación")
        }

        NavRow {
            icon: "settings_backup_restore"
            text: L10n.t("Puntos de restauración")
            subtext: L10n.t("Vuelve el sistema a como estaba antes de una instalación o de otra fecha")
            onClicked: root.nState.openSubPage("act.puntos")
        }
        NavRow {
            icon: "undo"
            text: L10n.t("Revertir una actualización")
            subtext: L10n.t("Reinstala la versión anterior de un paquete desde la caché de pacman")
            onClicked: root.nState.openSubPage("act.versiones")
        }
    }

    component Task: Card {
        id: task

        property string action

        signal run

        TextButton {
            type: TextButton.Tonal
            disabled: Paquetes.running
            text: task.action
            onClicked: task.run()
        }
    }
}
