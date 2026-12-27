import QtQuick
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Batería de un dispositivo: pila de Windows con su nivel y el porcentaje al lado
Row {
    id: root

    property real level // 0–1
    readonly property color ink: level <= 0.1 ? Fluent.critical : level <= 0.2 ? Fluent.caution : Fluent.text

    spacing: 6

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 25
        height: 12

        Rectangle {
            width: 22
            height: 12
            radius: 3
            color: "transparent"
            border.width: 1
            border.color: root.ink

            Rectangle {
                x: 2
                y: 2
                width: Math.max(2, (parent.width - 4) * root.level)
                height: parent.height - 4
                radius: 1.5
                color: root.ink
            }
        }
        Rectangle {
            x: 23
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 5
            radius: 1
            color: root.ink
        }
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: `${Math.round(root.level * 100)}%`
        color: root.ink
        font: Fluent.font(12)
    }
}
