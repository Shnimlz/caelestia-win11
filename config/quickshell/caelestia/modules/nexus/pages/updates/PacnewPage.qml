pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Los .pacnew de /etc: qué cambia en cada uno y con cuál quedarse
PageBase {
    id: root

    property string failure

    function solve(what: string, file: string): void {
        failure = "";
        act.exec(["pkexec", "--disable-internal-agent", Quickshell.shellPath("modules/nexus/pacnew.sh"), what, file]);
    }

    title: L10n.t("Archivos de configuración nuevos")

    Datos {
        id: data

        script: "modules/nexus/mantenimiento.py"
        cmd: "pacnew"
    }

    Process {
        id: act

        stderr: StdioCollector {
            id: why
        }
        onExited: code => {
            root.failure = code === 0 ? "" : code === 126 || code === 127 ? L10n.t("No se cambió nada: se canceló la contraseña.") : why.text.trim();
            data.reload();
        }
    }

    ContentDialog {
        id: ask

        property string file

        title: L10n.t("¿Usar la versión nueva?")
        message: L10n.t("Se perderán los cambios que tuviera %1. El archivo de ahora se guarda en /var/lib/caelestia-pacnew.").arg(file.replace(/\.pac\w+$/, ""))
        acceptLabel: L10n.t("Usar la nueva")
        accentCancel: true
        onAccepted: root.solve("usar", file)
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Cuando una actualización trae un archivo de configuración distinto del que tú o un programa cambiaron, pacman deja el nuevo al lado y no toca el tuyo. Si no sabes cuál elegir, conserva el actual.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }
        InfoBar {
            Layout.bottomMargin: 8
            visible: root.failure !== ""
            severity: "warning"
            title: L10n.t("No se pudo cambiar")
            message: root.failure
        }
        InfoBar {
            visible: data.busy && data.value === null
            title: L10n.t("Buscando…")
        }
        InfoBar {
            visible: data.value !== null && data.value.length === 0
            severity: "success"
            title: L10n.t("No hay archivos pendientes")
        }

        Repeater {
            model: data.value ?? []

            Expander {
                id: file

                required property var modelData

                icon: "difference"
                label: modelData.archivo
                subtext: [modelData.paquete, modelData.tipo === "pacnew" ? L10n.t("hay una versión nueva") : L10n.t("copia de la versión anterior"), modelData.legible ? L10n.t("%1 líneas entran y %2 salen").arg(modelData.mas).arg(modelData.menos) : ""].filter(x => x).join("  •  ")

                CodeBlock {
                    Layout.topMargin: 6
                    visible: file.modelData.legible
                    indent: 58
                    diff: true
                    text: file.modelData.diferencias
                }
                Card {
                    inner: true
                    label: L10n.t("¿Con cuál te quedas?")
                    subtext: file.modelData.legible ? L10n.t("En verde, lo que trae el nuevo; en rojo, lo que tiene el actual") : L10n.t("Solo el administrador puede leerlo, así que no se muestran las diferencias")

                    TextButton {
                        type: TextButton.Tonal
                        disabled: act.running
                        text: L10n.t("Usar la nueva")
                        onClicked: {
                            ask.file = file.modelData.nuevo;
                            ask.open = true;
                        }
                    }
                    TextButton {
                        disabled: act.running
                        text: L10n.t("Conservar la actual")
                        onClicked: root.solve("conservar", file.modelData.nuevo)
                    }
                }
            }
        }
    }
}
