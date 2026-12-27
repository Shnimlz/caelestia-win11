pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property string quickshellVersion
    property string cliVersion
    readonly property var pc: data.value

    readonly property var device: [["Nombre del dispositivo", SysInfo.hostname], ["Modelo", SysInfo.device || "—"], ["Procesador", pc?.cpu ? `${pc.cpu} (${pc.nucleos} hilos)` : "…"], ["RAM instalada", pc ? Medidas.gib(pc.ram) : "…"], ["Tarjeta gráfica", (pc?.gpu ?? []).join("\n") || "…"], ["Tipo de sistema", pc?.arq === "x86_64" ? "Sistema de 64 bits, procesador x64" : pc?.arq ?? "…"], ["Firmware", SysInfo.firmware || "—"]]
    readonly property var linux: [["Edición", SysInfo.osPrettyName || SysInfo.osName], ["Versión del kernel", SysInfo.kernel], ["Se instaló el", pc?.instalado > 0 ? Medidas.date(pc.instalado * 1000) : "—"], ["Compositor", `Hyprland ${pc?.hypr ?? ""}`], ["Shell", `Caelestia ${CUtils.version || ""}`], ["Quickshell", quickshellVersion || "…"], ["Qt", CUtils.qtVersion || "…"], ["Tiempo encendido", SysInfo.uptime]]

    function copy(title: string, rows: var): void {
        Quickshell.execDetached(["wl-copy", `${title}\n\n${rows.map(r => `${r[0]}\t${r[1]}`).join("\n")}`]);
    }

    title: "Acerca de"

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
            label: "Especificaciones del dispositivo"
            entries: root.device
        }

        Specs {
            icon: "terminal"
            label: "Especificaciones de Linux"
            entries: root.linux
        }

        SectionHeader {
            text: "Relacionado"
        }

        NavRow {
            icon: "verified"
            text: "Activación"
            subtext: "Estado de activación y licencia"
            onClicked: root.nState.open("system/activacion")
        }
        NavRow {
            icon: "hard_drive"
            text: "Almacenamiento"
            subtext: "Espacio en tus discos"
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
                text: copied.running ? "Copiado" : "Copiar"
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
