import QtQuick
import Quickshell.Io
import Caelestia.Plugins
import Caelestia.State
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var auto: Array.from(Plugins.plugins).find(p => p.id === "deeadly137/autogamemode") ?? null
    property string daemon: "…"

    title: L10n.t("Modo de juego")

    Process {
        running: true
        command: ["sh", "-c", "command -v gamemoded >/dev/null && gamemoded -s 2>/dev/null || echo falta"]
        stdout: StdioCollector {
            onStreamFinished: root.daemon = text.includes("falta") ? L10n.t("No está instalado (paquete gamemode)") : / active/.test(text) ? L10n.t("En marcha: hay un juego usándolo") : L10n.t("Listo; se activa cuando un juego lo pide")
        }
    }

    PageColumn {
        page: root

        ToggleRow {
            icon: "sports_esports"
            text: L10n.t("Modo de juego")
            subtext: L10n.t("Quita animaciones, desenfoque, sombras y huecos de Hyprland para dejar la gráfica libre")
            checked: RuntimeState.gameMode
            onToggled: RuntimeState.gameMode = checked
        }

        SectionHeader {
            visible: root.auto !== null
            text: L10n.t("Automático")
        }

        NavRow {
            visible: root.auto !== null
            icon: "auto_mode"
            text: L10n.t("Activarlo solo al abrir un juego")
            subtext: root.auto?.enabled ? L10n.t("Lo hace el plugin Auto Game Mode") : L10n.t("El plugin Auto Game Mode está apagado")
            onClicked: {
                root.nState.selectedPluginDir = root.auto.dir;
                root.nState.open("apps/plugins/plugins.detalle");
            }
        }

        SectionHeader {
            text: L10n.t("Sistema")
        }

        InfoRow {
            icon: "memory"
            label: L10n.t("GameMode de Feral")
            subtext: L10n.t("Sube la frecuencia del procesador y la gráfica mientras juegas")
            value: root.daemon
        }
        NavRow {
            icon: "developer_board"
            text: L10n.t("Tarjeta gráfica")
            subtext: L10n.t("Comprueba si rinde todo lo que puede: energía, Resizable BAR, sombreadores y VRR")
            onClicked: root.nState.openSubPage("juego.grafica")
        }
        NavRow {
            icon: "speed"
            text: L10n.t("Modo de energía")
            subtext: L10n.t("Rendimiento, equilibrado o ahorro")
            onClicked: root.nState.open("system/energia")
        }
    }
}
