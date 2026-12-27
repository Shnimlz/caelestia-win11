import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Opción de un grupo dentro de un Expander
Item {
    id: root

    property string text
    property bool checked

    signal clicked

    implicitWidth: 200
    implicitHeight: 44
    Layout.fillWidth: true

    StateLayer {
        id: layer

        radius: 0
        onClicked: root.clicked()
    }

    Rectangle {
        x: 58
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        radius: 10
        color: root.checked ? Fluent.accent : Fluent.control
        border.width: root.checked ? 0 : 1
        border.color: Fluent.strongStroke

        Rectangle {
            readonly property int size: root.checked ? layer.pressed ? 10 : layer.containsMouse ? 14 : 12 : 0

            anchors.centerIn: parent
            width: size
            height: size
            radius: size / 2
            color: Fluent.onAccent

            Behavior on width {
                NumberAnimation {
                    duration: Fluent.normal
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    StyledText {
        x: 90
        width: parent.width - 106
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        elide: Text.ElideRight
    }
}
