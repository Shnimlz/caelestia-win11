pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var failed: [...(data.value?.sistema ?? []).map(u => ({ unit: u, user: false })), ...(data.value?.usuario ?? []).map(u => ({ unit: u, user: true }))]
    readonly property int errors: (data.value?.errores ?? []).reduce((a, e) => a + e.n, 0)

    title: "Solucionar problemas"

    Datos {
        id: data

        cmd: "fallos"
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 12
            severity: data.value === null ? "info" : root.failed.length > 0 ? "warning" : "success"
            title: data.busy ? "Comprobando…" : root.failed.length > 0 ? `Hay ${root.failed.length} servicios con fallos` : "No hay servicios con fallos"
            message: data.busy ? "" : root.errors > 0 ? `El registro de este arranque tiene ${root.errors} errores. Unos cuantos son normales.` : "El registro de este arranque no tiene errores."
            action: "Volver a comprobar"
            onClicked: data.reload()
        }

        Repeater {
            model: root.failed

            Card {
                id: unit

                required property var modelData

                icon: "error"
                label: modelData.unit
                subtext: modelData.user ? "Servicio de tu usuario" : "Servicio del sistema"

                TextButton {
                    type: TextButton.Tonal
                    text: "Ver registro"
                    onClicked: Terminal.run(`journalctl ${unit.modelData.user ? "--user " : ""}-b -u '${unit.modelData.unit}' --no-pager | tail -n 60`, unit.modelData.unit)
                }
                TextButton {
                    type: TextButton.Filled
                    text: "Reiniciar"
                    onClicked: Terminal.run(`systemctl ${unit.modelData.user ? "--user " : ""}restart '${unit.modelData.unit}' && systemctl ${unit.modelData.user ? "--user " : ""}status '${unit.modelData.unit}' --no-pager`, `Reiniciar ${unit.modelData.unit}`)
                }
            }
        }

        Expander {
            visible: root.errors > 0
            icon: "list_alt"
            label: "Errores de este arranque"
            subtext: "Programas que más errores han escrito en el registro"
            open: true

            Repeater {
                model: data.value?.errores ?? []

                InfoRow {
                    required property var modelData

                    inner: true
                    label: modelData.name
                    value: modelData.n === 1 ? "1 error" : `${modelData.n} errores`
                }
            }
        }

        RowButton {
            icon: "terminal"
            text: "Visor de eventos"
            subtext: "Abre el registro completo de este arranque en la terminal"
            trailingIcon: "open_in_new"
            onClicked: Terminal.run("journalctl -b -p 4 -e", "Registro del sistema")
        }
    }
}
