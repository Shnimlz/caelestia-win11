import QtQuick
import QtQuick.Templates
import qs.modules.nexus.fluent

// Control deslizante de WinUI: pista de 4 px y tirador de 20 px con el punto de énfasis
Slider {
    id: root

    property int radius
    property bool wavy
    property bool animateWave
    property bool interactionOnMove: true
    property color fgColour: enabled ? Fluent.accent : Fluent.accentDisabled
    property color bgColour: enabled ? Fluent.strongStroke : Fluent.accentDisabled
    readonly property bool dragging: mouse.pressed
    property real shown: dragging ? mouse.at : visualPosition
    readonly property real pos: shown

    signal interaction(v: real)

    implicitWidth: 200
    implicitHeight: 32

    contentItem: Item {
        anchors.fill: parent

        Rectangle {
            id: track

            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 20
            height: 4
            radius: 2
            color: root.bgColour

            Rectangle {
                width: parent.width * root.shown
                height: parent.height
                radius: 2
                color: root.fgColour
            }
        }

        Rectangle {
            x: track.x + track.width * root.shown - 10
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 10
            color: Fluent.thumb
            border.width: 1
            border.color: Fluent.controlEdge

            Rectangle {
                readonly property int size: mouse.pressed ? 10 : mouse.containsMouse ? 14 : 12

                anchors.centerIn: parent
                width: size
                height: size
                radius: size / 2
                color: root.fgColour

                Behavior on width {
                    NumberAnimation {
                        duration: Fluent.normal
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: Fluent.normal
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    MouseArea {
        id: mouse

        property real at

        function follow(x: real): void {
            at = Math.max(0, Math.min(1, (x - 10) / (width - 20)));
        }

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onPressed: e => {
            follow(e.x);
            if (root.interactionOnMove)
                root.interaction(at);
        }
        onPositionChanged: e => {
            if (!pressed)
                return;
            follow(e.x);
            if (root.interactionOnMove)
                root.interaction(at);
        }
        onReleased: root.interaction(at)
        onWheel: e => e.accepted = false
    }
}
