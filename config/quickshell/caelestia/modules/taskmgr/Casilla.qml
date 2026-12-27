import QtQuick
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Casilla de verificación de WinUI
Item {
    id: root

    property string text
    property bool checked

    signal toggled

    implicitWidth: label.x + label.implicitWidth
    implicitHeight: 32

    Rectangle {
        id: box

        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        radius: 4
        color: root.checked ? mouse.containsMouse ? Fluent.accentHover : Fluent.accent : mouse.containsMouse ? Fluent.controlHover : Fluent.control
        border.width: root.checked ? 0 : 1
        border.color: Fluent.strongStroke

        MaterialIcon {
            anchors.centerIn: parent
            visible: root.checked
            text: "check"
            size: 15
            weight: Font.Medium
            color: Fluent.onAccent
        }
    }

    StyledText {
        id: label

        x: 30
        width: Math.min(implicitWidth, Math.max(60, root.width - 30))
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        elide: Text.ElideRight
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.toggled()
    }
}
