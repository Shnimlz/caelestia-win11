import QtQuick
import qs.modules.launcher

// Botón pequeño de cabecera: «Todas las aplicaciones ›», «Más ›», «‹ Atrás»
Win11Surface {
    id: root

    required property string text
    property bool back: false

    filled: true
    implicitWidth: row.implicitWidth + 20
    implicitHeight: 24

    Row {
        id: row

        anchors.centerIn: parent
        layoutDirection: root.back ? Qt.RightToLeft : Qt.LeftToRight
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Win11.text
            font: Win11.font(12)
        }

        Win11Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.back ? "chevron_left" : "chevron_right"
            color: Win11.text2
            size: 15
        }
    }
}
