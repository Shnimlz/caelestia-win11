import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Models
import qs.services
import qs.components.filedialog
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Tu información")

    Process {
        id: copy

        onExited: code => {
            if (code === 0)
                face.version++;
        }
    }

    PageColumn {
        page: root

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 20
            spacing: 6

            Avatar {
                id: face

                Layout.alignment: Qt.AlignHCenter
                size: 148
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                text: SysInfo.user
                font: Fluent.font(20, Font.DemiBold)
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: L10n.t("Cuenta local")
                color: Fluent.text2
            }
        }

        Card {
            icon: "photo_camera"
            label: L10n.t("Ajusta tu foto")
            subtext: L10n.t("Se guarda en ~/.face; la usan también el menú Inicio y la pantalla de bloqueo")

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Examinar archivos")
                onClicked: browse.open()
            }
        }
    }

    FileDialog {
        id: browse

        title: L10n.t("Elige una foto")
        filters: FileSystemModel.Images
        onAccepted: path => {
            // Guarda la anterior por si te arrepientes
            copy.command = ["sh", "-c", '[ -e "$2" ] && cp "$2" "$2.anterior"; cp "$1" "$2"', "_", path, `${Paths.home}/.face`];
            copy.running = true;
        }
    }
}
