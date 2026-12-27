pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property string quickshellVersion
    property string cliVersion
    readonly property var pc: data.value

    readonly property var device: [[L10n.t("Nombre del dispositivo"), SysInfo.hostname], [L10n.t("Modelo"), SysInfo.device || "—"], [L10n.t("Procesador"), pc?.cpu ? L10n.t("%1 (%2 hilos)").arg(pc.cpu).arg(pc.nucleos) : "…"], [L10n.t("RAM instalada"), pc ? Medidas.gib(pc.ram) : "…"], [L10n.t("Tarjeta gráfica"), (pc?.gpu ?? []).join("\n") || "…"], [L10n.t("Tipo de sistema"), pc?.arq === "x86_64" ? L10n.t("Sistema de 64 bits, procesador x64") : pc?.arq ?? "…"], [L10n.t("Firmware"), SysInfo.firmware || "—"]]
    readonly property var linux: [[L10n.t("Edición"), SysInfo.osPrettyName || SysInfo.osName], [L10n.t("Versión del kernel"), SysInfo.kernel], [L10n.t("Se instaló el"), pc?.instalado > 0 ? Medidas.date(pc.instalado * 1000) : "—"], [L10n.t("Compositor"), `Hyprland ${pc?.hypr ?? ""}`], ["Shell", `Caelestia ${CUtils.version || ""}`], ["Quickshell", quickshellVersion || "…"], ["Qt", CUtils.qtVersion || "…"], [L10n.t("Tiempo encendido"), SysInfo.uptime]]

    function copy(title: string, rows: var): void {
        Quickshell.execDetached(["wl-copy", `${title}\n\n${rows.map(r => `${r[0]}\t${r[1]}`).join("\n")}`]);
    }

    title: L10n.t("Acerca de")

    Datos {
        id: data

        cmd: "equipo"
    }

    Process {
        running: true
        command: ["quickshell", "--version"]
        stdout: StdioCollector {
            onStreamFinished: root.quickshellVersion = text.trim().split(" ")[1] ?? ""
        }
    }

    PageColumn {
        page: root

        DeviceHeader {
            nState: root.nState
            showActions: false
        }

        Specs {
            icon: "computer"
            label: L10n.t("Especificaciones del dispositivo")
            entries: root.device
        }

        Specs {
            icon: "terminal"
            label: L10n.t("Especificaciones de Linux")
            entries: root.linux
        }

        SectionHeader {
            text: L10n.t("Relacionado")
        }

        NavRow {
            icon: "verified"
            text: L10n.t("Activación")
            subtext: L10n.t("Estado de activación y licencia")
            onClicked: root.nState.open("system/activacion")
        }
        NavRow {
            icon: "hard_drive"
            text: L10n.t("Almacenamiento")
            subtext: L10n.t("Espacio en tus discos")
            onClicked: root.nState.open("system/almacenamiento")
        }
    }

    component Specs: Expander {
        id: specs

        property var entries: []

        open: true
        trailing: [
            TextButton {
                type: TextButton.Tonal
                text: copied.running ? L10n.t("Copiado") : L10n.t("Copiar")
                onClicked: {
                    root.copy(specs.label, specs.entries);
                    copied.restart();
                }

                Timer {
                    id: copied

                    interval: 1500
                }
            }
        ]

        Repeater {
            model: specs.entries

            InfoRow {
                required property var modelData

                inner: true
                label: modelData[0]
                value: modelData[1]
            }
        }
    }
}
