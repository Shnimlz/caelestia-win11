pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property var items: []

    title: L10n.t("Portapapeles")

    Process {
        id: list

        running: true
        command: ["sh", "-c", "cliphist list | head -n 25"]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l).map(l => ({ line: l, text: l.slice(l.indexOf("\t") + 1) }))
        }
    }

    Process {
        id: wipe

        command: ["cliphist", "wipe"]
        onExited: list.running = true
    }

    PageColumn {
        page: root

        Card {
            icon: "history"
            label: L10n.t("Historial del portapapeles")
            subtext: L10n.t("Guarda lo que copias (texto e imágenes) para volver a usarlo. Lo lleva cliphist.")
        }

        Card {
            icon: "delete_sweep"
            label: L10n.t("Borrar los datos del portapapeles")
            subtext: L10n.t("Borra todo el historial guardado en este equipo")

            TextButton {
                type: TextButton.Tonal
                disabled: root.items.length === 0
                text: L10n.t("Borrar")
                onClicked: confirm.open = true
            }
        }

        SectionHeader {
            text: L10n.t("Lo último que has copiado")
        }

        // Tapado hasta pedirlo: aquí suele haber contraseñas
        Expander {
            icon: "visibility"
            label: root.items.length === 0 ? L10n.t("No hay nada guardado") : L10n.t("Mostrar %1 elementos").arg(root.items.length)
            subtext: L10n.t("Haz clic en uno para volver a copiarlo")

            Repeater {
                model: root.items

                Card {
                    required property var modelData

                    inner: true
                    clickable: true
                    trailingIcon: "content_copy"
                    label: modelData.text.trim()
                    labelLines: 1
                    onClicked: Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "_", modelData.line])
                }
            }
        }
    }

    ContentDialog {
        id: confirm

        title: L10n.t("¿Borrar el historial del portapapeles?")
        message: L10n.t("Se borrará todo lo guardado. No se puede deshacer.")
        acceptLabel: L10n.t("Borrar")
        accentCancel: true
        onAccepted: wipe.running = true
    }
}
