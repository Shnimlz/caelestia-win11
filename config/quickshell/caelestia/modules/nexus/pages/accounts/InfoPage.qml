import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components.filedialog
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Tu información"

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
                text: "Cuenta local"
                color: Fluent.text2
            }
        }

        Card {
            icon: "photo_camera"
            label: "Ajusta tu foto"
            subtext: "Se guarda en ~/.face; la usan también el menú Inicio y la pantalla de bloqueo"

            TextButton {
                type: TextButton.Tonal
                text: "Examinar archivos"
                onClicked: browse.open()
            }
        }
    }

    FileDialog {
        id: browse

        title: "Elige una foto"
        filterLabel: "Imágenes"
        filters: Images.validImageExtensions
        onAccepted: path => {
            // Guarda la anterior por si te arrepientes
            copy.command = ["sh", "-c", '[ -e "$2" ] && cp "$2" "$2.anterior"; cp "$1" "$2"', "_", path, `${Paths.home}/.face`];
            copy.running = true;
        }
    }
}
