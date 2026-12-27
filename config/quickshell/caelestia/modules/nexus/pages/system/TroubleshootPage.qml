pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var failed: [...(data.value?.sistema ?? []).map(u => ({ unit: u, user: false })), ...(data.value?.usuario ?? []).map(u => ({ unit: u, user: true }))]
    readonly property int errors: (data.value?.errores ?? []).reduce((a, e) => a + e.n, 0)

    title: L10n.t("Solucionar problemas")

    Datos {
        id: data

        cmd: "fallos"
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 12
            severity: data.value === null ? "info" : root.failed.length > 0 ? "warning" : "success"
            title: data.busy ? L10n.t("Comprobando…") : root.failed.length > 0 ? L10n.t("Hay %1 servicios con fallos").arg(root.failed.length) : L10n.t("No hay servicios con fallos")
            message: data.busy ? "" : root.errors > 0 ? L10n.t("El registro de este arranque tiene %1 errores. Unos cuantos son normales.").arg(root.errors) : L10n.t("El registro de este arranque no tiene errores.")
            action: L10n.t("Volver a comprobar")
            onClicked: data.reload()
        }

        Repeater {
            model: root.failed

            Expander {
                id: unit

                required property var modelData
                readonly property string kind: modelData.user ? "usuario" : "sistema"

                icon: "error"
                label: modelData.unit
                subtext: restart.running ? L10n.t("Reiniciando…") : restart.failed ? L10n.t("Sigue fallando") : modelData.user ? L10n.t("Servicio de tu usuario") : L10n.t("Servicio del sistema")
                trailing: [
                    TextButton {
                        text: L10n.t("Reiniciar")
                        disabled: restart.running
                        onClicked: restart.running = true
                    }
                ]
                onOpenChanged: {
                    if (open && log.value === null)
                        log.reload();
                }

                Process {
                    id: restart

                    property bool failed

                    command: ["systemctl", ...(unit.modelData.user ? ["--user"] : []), "restart", "--", unit.modelData.unit]
                    onExited: code => {
                        failed = code !== 0;
                        log.reload();
                        if (!failed)
                            data.reload();
                    }
                }
                Datos {
                    id: log

                    auto: false
                    script: "modules/nexus/mantenimiento.py"
                    cmd: "unidad"
                    args: [unit.modelData.unit, unit.kind]
                }
                InfoRow {
                    inner: true
                    visible: !!log.value?.descripcion
                    label: L10n.t("Descripción")
                    value: log.value?.descripcion ?? ""
                }
                CodeBlock {
                    Layout.topMargin: 6
                    indent: 58
                    text: log.value?.registro ?? L10n.t("Cargando…")
                }
            }
        }

        Expander {
            visible: root.errors > 0
            icon: "list_alt"
            label: L10n.t("Errores de este arranque")
            subtext: L10n.t("Programas que más errores han escrito en el registro")
            open: true

            Repeater {
                model: data.value?.errores ?? []

                InfoRow {
                    required property var modelData

                    inner: true
                    label: modelData.name
                    value: modelData.n === 1 ? L10n.t("1 error") : L10n.t("%1 errores").arg(modelData.n)
                }
            }
        }

        NavRow {
            icon: "event_note"
            text: L10n.t("Visor de eventos")
            subtext: L10n.t("Todo lo que han anotado el sistema y los programas desde que encendiste el equipo")
            onClicked: root.nState.open("system/eventos")
        }
    }
}
