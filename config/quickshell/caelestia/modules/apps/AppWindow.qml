import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Ventana de una aplicación, con la barra de título de Windows 11. `bar` va dentro de la barra.
FloatingWindow {
    id: win

    property string icon
    property bool dark // el visor de fotos es oscuro siempre
    property bool chrome: true
    property alias bar: slot.data
    default property alias body: area.data
    readonly property color ink: dark ? "#ffffff" : Fluent.text

    signal closing

    color: dark ? "#1c1c1c" : Fluent.mica
    minimumSize.width: 480
    minimumSize.height: 320
    contentItem.Tokens.screen: "Windows11"
    onVisibleChanged: {
        if (!visible)
            Qt.quit();
    }

    Mica {
        anchors.fill: parent
        visible: !win.dark
    }

    Item {
        id: area

        anchors.fill: parent
        anchors.topMargin: win.chrome ? 40 : 0
    }

    MouseArea {
        width: parent.width
        height: 40
        visible: win.chrome
        onPositionChanged: {
            if (pressed)
                win.startSystemMove();
        }
        onDoubleClicked: win.maximized = !win.maximized

        Image {
            id: badge

            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            sourceSize: Qt.size(36, 36)
            source: Quickshell.iconPath(win.icon, true)
        }
        Item {
            id: slot

            anchors.left: badge.right
            anchors.leftMargin: 10
            anchors.right: buttons.left
            height: parent.height
        }
        Row {
            id: buttons

            anchors.right: parent.right

            Cap {
                icon: "remove"
                onClicked: Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.global("caelestia:aeroMinimize")'])
            }
            Cap {
                icon: win.maximized ? "filter_none" : "crop_square"
                onClicked: win.maximized = !win.maximized
            }
            Cap {
                icon: "close"
                danger: true
                onClicked: win.closing()
            }
        }
    }

    component Cap: MouseArea {
        id: cap

        property string icon
        property bool danger

        width: 46
        height: 40
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            color: !cap.containsMouse ? "transparent" : cap.danger ? "#c42b1c" : win.dark ? Qt.rgba(1, 1, 1, 0.09) : Fluent.hover
        }
        MaterialIcon {
            anchors.centerIn: parent
            text: cap.icon
            size: 14
            color: cap.danger && cap.containsMouse ? "#ffffff" : win.ink
        }
    }
}
