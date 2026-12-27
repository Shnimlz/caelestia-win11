import QtQuick
import QtQuick.Templates
import qs.modules.nexus.fluent

// Interruptor de WinUI: 40 × 20, el punto crece al pasar y se estira al pulsar
Switch {
    id: root

    property int cLayer: 1
    property bool disabled

    enabled: !disabled
    implicitWidth: implicitIndicatorWidth
    implicitHeight: implicitIndicatorHeight

    indicator: Rectangle {
        implicitWidth: 40
        implicitHeight: 20
        radius: 10
        color: {
            if (root.checked)
                return root.disabled ? Fluent.accentDisabled : root.pressed ? Fluent.accentPressed : root.hovered ? Fluent.accentHover : Fluent.accent;
            return root.pressed ? Fluent.controlPressed : root.hovered ? Fluent.hover : "transparent";
        }
        border.width: root.checked ? 0 : 1
        border.color: root.disabled ? Fluent.textDisabled : Fluent.strongStroke

        Behavior on color {
            ColorAnimation {
                duration: Fluent.fast
            }
        }

        Rectangle {
            readonly property int size: root.pressed || root.hovered ? 14 : 12
            readonly property int gap: (20 - height) / 2

            anchors.verticalCenter: parent.verticalCenter
            width: root.pressed ? 17 : size
            height: size
            radius: height / 2
            x: root.checked ? parent.width - width - gap : gap
            color: root.checked ? (root.disabled ? Fluent.mica : Fluent.onAccent) : root.disabled ? Fluent.textDisabled : Fluent.text2

            Behavior on x {
                NumberAnimation {
                    duration: Fluent.normal
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on width {
                NumberAnimation {
                    duration: Fluent.fast
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: Fluent.fast
                }
            }
        }
    }
}
