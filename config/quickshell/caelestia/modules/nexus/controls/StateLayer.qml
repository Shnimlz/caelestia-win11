import QtQuick
import qs.modules.nexus.fluent

// Relleno al pasar y al pulsar, sin la onda de Material. Conserva la interfaz del original.
MouseArea {
    id: root

    property bool disabled
    property bool showHoverBackground: true
    property bool manualPressOverride
    property bool manualHoverOverride
    property bool shapeMorph
    property real stateOpacity: 1
    readonly property alias rect: base

    property color color: Fluent.text
    property color hoverColor: Fluent.hover
    property color pressedColor: Fluent.pressed
    property alias radius: base.radius
    property alias topLeftRadius: base.topLeftRadius
    property alias topRightRadius: base.topRightRadius
    property alias bottomLeftRadius: base.bottomLeftRadius
    property alias bottomRightRadius: base.bottomRightRadius

    function press(x: real, y: real): void {
    }

    anchors.fill: parent
    enabled: !disabled
    hoverEnabled: true

    Rectangle {
        id: base

        anchors.fill: parent
        radius: Fluent.radius
        color: root.disabled || !root.showHoverBackground ? "transparent" : root.pressed || root.manualPressOverride ? root.pressedColor : root.containsMouse || root.manualHoverOverride ? root.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Fluent.fast
            }
        }
    }
}
