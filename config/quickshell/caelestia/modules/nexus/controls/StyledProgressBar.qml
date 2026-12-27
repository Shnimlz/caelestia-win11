import QtQuick
import qs.modules.nexus.fluent

// ProgressBar de WinUI: 3 px de énfasis sobre una pista de 1 px
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property bool indeterminate
    property color fgColour: Fluent.accent
    property color bgColour: Fluent.strongStroke
    property bool wavy
    property bool wavePaused
    readonly property real visualPosition: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0

    implicitWidth: 200
    implicitHeight: 3
    clip: indeterminate

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.height > 3 ? root.height : 1
        radius: height / 2
        color: root.height > 3 ? Fluent.control : root.bgColour
        visible: !root.indeterminate
    }

    Rectangle {
        id: bar

        visible: !root.indeterminate
        width: parent.width * root.visualPosition
        height: parent.height
        radius: height / 2
        color: root.fgColour

        Behavior on width {
            NumberAnimation {
                duration: 367
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        visible: root.indeterminate
        width: parent.width * 0.4
        height: parent.height
        radius: height / 2
        color: root.fgColour

        NumberAnimation on x {
            running: root.indeterminate && root.visible
            from: -root.width * 0.4
            to: root.width
            duration: 1500
            loops: Animation.Infinite
            easing.type: Easing.InOutQuad
        }
    }
}
