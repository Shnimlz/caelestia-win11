pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.Models
import qs.components.filedialog
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property bool waywallen
    readonly property bool external: waywallen && !Config.background.wallpaperEnabled

    title: L10n.t("Fondo")

    Process {
        running: true
        command: ["pgrep", "-x", "waywallen|waywallen-daemon"]
        onExited: code => {
            if (code === 0)
                root.waywallen = true;
            else
                find.running = true;
        }
    }
    Process {
        id: find

        command: ["sh", "-c", "command -v waywallen"]
        onExited: code => root.waywallen = code === 0
    }

    PageColumn {
        page: root

        DesktopThumb {
            Layout.preferredWidth: Math.min(360, root.cappedWidth)
            Layout.preferredHeight: Layout.preferredWidth * 0.5625
            Layout.bottomMargin: 16
            showWindow: false
        }

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.external
            title: L10n.t("El fondo lo dibuja Waywallen")
            message: L10n.t("Es un programa aparte, con fondos animados. Se cambia desde su ventana.")
            action: L10n.t("Abrir Waywallen")
            onClicked: Quickshell.execDetached(["gtk-launch", "org.waywallen.waywallen"])
        }

        ToggleRow {
            icon: "wallpaper"
            text: L10n.t("Fondo de Caelestia")
            subtext: root.external ? L10n.t("Si lo activas, taparás el de Waywallen") : L10n.t("El shell dibuja la imagen de fondo")
            checked: Config.background.wallpaperEnabled
            onToggled: GlobalConfig.background.wallpaperEnabled = checked
        }

        SectionHeader {
            text: L10n.t("Personaliza el fondo")
        }

        ConnectedRect {
            visible: Wallpapers.model.entries.length > 0
            Layout.fillWidth: true
            implicitHeight: recent.implicitHeight + 62
            opacity: enabled ? 1 : 0.5
            enabled: Config.background.wallpaperEnabled

            StyledText {
                x: 16
                y: 14
                text: L10n.t("Imágenes recientes")
            }

            Row {
                id: recent

                readonly property real cell: (width - 4 * 10) / 5

                x: 16
                y: 46
                width: parent.width - 32
                spacing: 10

                Repeater {
                    model: [...Wallpapers.model.entries].slice(0, 5)

                    WallItem {
                        required property var modelData

                        width: recent.cell
                        height: imgHeight
                        source: modelData?.path ?? ""
                        selected: modelData?.path === Wallpapers.current
                        onClicked: Wallpapers.setWallpaper(modelData.path)
                    }
                }
            }
        }

        Card {
            icon: "photo_library"
            label: L10n.t("Elegir una foto")
            subtext: L10n.t("Tu carpeta: %1").arg(Paths.shortenHome(LibConfig.wallpapersDir))
            disabled: !Config.background.wallpaperEnabled

            TextButton {
                type: TextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                text: L10n.t("Ver todas")
                onClicked: root.nState.openSubPage("fondos")
            }
            TextButton {
                type: TextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                text: L10n.t("Examinar fotos")
                onClicked: browse.open()
            }
        }

        ToggleRow {
            icon: "palette"
            text: L10n.t("Colores a juego con el fondo")
            subtext: L10n.t("Elige el estilo de color según la imagen")
            checked: LibConfig.smartFlavour
            onToggled: LibConfig.smartFlavour = checked
        }
        ToggleRow {
            icon: "contrast"
            text: L10n.t("Modo claro u oscuro según el fondo")
            checked: LibConfig.smartMode
            onToggled: LibConfig.smartMode = checked
        }

        SectionHeader {
            text: L10n.t("En el escritorio")
        }

        ToggleRow {
            icon: "schedule"
            text: L10n.t("Reloj en el escritorio")
            checked: Config.background.desktopClock.enabled
            onToggled: GlobalConfig.background.desktopClock.enabled = checked
        }
        ToggleRow {
            icon: "graphic_eq"
            text: L10n.t("Visualizador de sonido")
            subtext: L10n.t("Barras que se mueven con la música")
            checked: Config.background.visualiser.enabled
            onToggled: GlobalConfig.background.visualiser.enabled = checked
        }
    }

    FileDialog {
        id: browse

        title: L10n.t("Elige una imagen o un vídeo")
        filters: FileSystemModel.Images | FileSystemModel.Videos
        onAccepted: path => Wallpapers.setWallpaper(path)
    }
}
