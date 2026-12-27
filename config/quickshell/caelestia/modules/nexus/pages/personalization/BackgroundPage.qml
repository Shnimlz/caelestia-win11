pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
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

    title: "Fondo"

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
            title: "El fondo lo dibuja Waywallen"
            message: "Es un programa aparte, con fondos animados. Se cambia desde su ventana."
            action: "Abrir Waywallen"
            onClicked: Quickshell.execDetached(["gtk-launch", "org.waywallen.waywallen"])
        }

        ToggleRow {
            icon: "wallpaper"
            text: "Fondo de Caelestia"
            subtext: root.external ? "Si lo activas, taparás el de Waywallen" : "El shell dibuja la imagen de fondo"
            checked: Config.background.wallpaperEnabled
            onToggled: GlobalConfig.background.wallpaperEnabled = checked
        }

        SectionHeader {
            text: "Personaliza el fondo"
        }

        ConnectedRect {
            visible: Wallpapers.list.length > 0
            Layout.fillWidth: true
            implicitHeight: recent.implicitHeight + 62
            opacity: enabled ? 1 : 0.5
            enabled: Config.background.wallpaperEnabled

            StyledText {
                x: 16
                y: 14
                text: "Imágenes recientes"
            }

            Row {
                id: recent

                readonly property real cell: (width - 4 * 10) / 5

                x: 16
                y: 46
                width: parent.width - 32
                spacing: 10

                Repeater {
                    model: [...Wallpapers.list].slice(0, 5)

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
            label: "Elegir una foto"
            subtext: `Tu carpeta: ${Paths.shortenHome(Paths.wallsdir)}`
            disabled: !Config.background.wallpaperEnabled

            TextButton {
                type: TextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                text: "Ver todas"
                onClicked: root.nState.openSubPage("fondos")
            }
            TextButton {
                type: TextButton.Tonal
                disabled: !Config.background.wallpaperEnabled
                text: "Examinar fotos"
                onClicked: browse.open()
            }
        }

        ToggleRow {
            icon: "palette"
            text: "Colores a juego con el fondo"
            subtext: "Elige el modo claro u oscuro y la variante según la imagen"
            checked: GlobalConfig.services.smartScheme
            onToggled: GlobalConfig.services.smartScheme = checked
        }

        SectionHeader {
            text: "En el escritorio"
        }

        ToggleRow {
            icon: "schedule"
            text: "Reloj en el escritorio"
            checked: Config.background.desktopClock.enabled
            onToggled: GlobalConfig.background.desktopClock.enabled = checked
        }
        ToggleRow {
            icon: "graphic_eq"
            text: "Visualizador de sonido"
            subtext: "Barras que se mueven con la música"
            checked: Config.background.visualiser.enabled
            onToggled: GlobalConfig.background.visualiser.enabled = checked
        }
    }

    FileDialog {
        id: browse

        title: "Elige una imagen"
        filterLabel: "Imágenes"
        filters: Images.validImageExtensions
        onAccepted: path => Wallpapers.setWallpaper(path)
    }
}
