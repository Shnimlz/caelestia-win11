pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.modules.win11

// Botón de inicio de Windows 11: cuatro cristales azules que se encogen al pulsar y rebotan al soltar
StyledRect {
    id: root

    readonly property ScreenState screenState: ShellState.forActive()
    readonly property bool isOpen: screenState?.launcher ?? false

    implicitWidth: 38
    implicitHeight: 38
    radius: Tokens.rounding.small
    color: Qt.alpha(Colours.palette.onSurface, isOpen ? 0.12 : mouseArea.containsMouse ? 0.08 : 0)

    Component.onCompleted: QuickLink.startItem = root

    Behavior on color {
        CAnim {}
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                return QuickLink.toggle();
            const st = ShellState.forActive();
            if (st)
                st.launcher = !st.launcher;
        }
    }

    Grid {
        anchors.centerIn: parent
        columns: 2
        spacing: 1.5
        scale: mouseArea.pressed ? 0.78 : 1

        Behavior on scale {
            NumberAnimation {
                duration: mouseArea.pressed ? 90 : 380
                easing.type: mouseArea.pressed ? Easing.OutQuad : Easing.OutBack
                easing.overshoot: 3
            }
        }

        Repeater {
            // Un solo degradado diagonal repartido entre los cuatro cristales
            model: [["#8be4ff", "#45c1f7"], ["#4fc8f9", "#2aa3ee"], ["#4fc8f9", "#2aa3ee"], ["#2fa9f0", "#0f78d4"]]

            Rectangle {
                required property var modelData

                width: 10.5
                height: 10.5
                radius: 1.5
                antialiasing: true
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: modelData[0]
                    }
                    GradientStop {
                        position: 1
                        color: modelData[1]
                    }
                }
            }
        }
    }
}
