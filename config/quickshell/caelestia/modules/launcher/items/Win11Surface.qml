import QtQuick
import qs.modules.launcher

// Superficie pulsable de Windows 11: esquinas de 4 px y relleno sutil al pasar y al pulsar.
Rectangle {
    id: root

    property bool selected: false
    property bool filled: false
    readonly property alias hovered: mouse.containsMouse
    readonly property alias down: mouse.pressed

    signal clicked()
    signal rightClicked(x: real, y: real)

    radius: 4
    color: mouse.pressed ? Win11.pressed : mouse.containsMouse || selected ? Win11.hover : filled ? Win11.control : "transparent"
    border.width: filled ? 1 : 0
    border.color: Win11.divider

    Behavior on color {
        ColorAnimation {
            duration: 83
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.rightClicked(event.x, event.y);
            else
                root.clicked();
        }
    }
}
