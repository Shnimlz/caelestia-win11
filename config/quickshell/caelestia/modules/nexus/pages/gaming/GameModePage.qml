import QtQuick
import Quickshell.Io
import Caelestia.Plugins
import Caelestia.State
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var auto: Array.from(Plugins.plugins).find(p => p.id === "deeadly137/autogamemode") ?? null
    property string daemon: "…"

    title: "Modo de juego"

    Process {
        running: true
        command: ["sh", "-c", "command -v gamemoded >/dev/null && gamemoded -s 2>/dev/null || echo falta"]
        stdout: StdioCollector {
            onStreamFinished: root.daemon = text.includes("falta") ? "No está instalado (paquete gamemode)" : / active/.test(text) ? "En marcha: hay un juego usándolo" : "Listo; se activa cuando un juego lo pide"
        }
    }

    PageColumn {
        page: root

        ToggleRow {
            icon: "sports_esports"
            text: "Modo de juego"
            subtext: "Quita animaciones, desenfoque, sombras y huecos de Hyprland para dejar la gráfica libre"
            checked: RuntimeState.gameMode
            onToggled: RuntimeState.gameMode = checked
        }

        SectionHeader {
            visible: root.auto !== null
            text: "Automático"
        }

        NavRow {
            visible: root.auto !== null
            icon: "auto_mode"
            text: "Activarlo solo al abrir un juego"
            subtext: root.auto?.enabled ? "Lo hace el plugin Auto Game Mode" : "El plugin Auto Game Mode está apagado"
            onClicked: {
                root.nState.selectedPluginDir = root.auto.dir;
                root.nState.open("apps/plugins/plugins.detalle");
            }
        }

        SectionHeader {
            text: "Sistema"
        }

        InfoRow {
            icon: "memory"
            label: "GameMode de Feral"
            subtext: "Sube la frecuencia del procesador y la gráfica mientras juegas"
            value: root.daemon
        }
        NavRow {
            icon: "speed"
            text: "Modo de energía"
            subtext: "Rendimiento, equilibrado o ahorro"
            onClicked: root.nState.open("system/energia")
        }
    }
}
