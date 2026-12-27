import QtQuick
import QtQuick.Shapes
import qs.modules.nexus.fluent

// ProgressRing: arco que gira mientras crece y encoge
Item {
    id: root

    property real implicitSize: 20
    property bool containsIcon
    property color color: Fluent.accent
    property bool running: visible

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Shape {
        id: ring

        property real sweep: 20

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: Math.max(2, root.width / 10)
            strokeColor: root.color
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - 2
                radiusY: root.height / 2 - 2
                startAngle: -90
                sweepAngle: ring.sweep
            }
        }

        RotationAnimator on rotation {
            running: root.running
            from: 0
            to: 360
            duration: 1000
            loops: Animation.Infinite
        }

        SequentialAnimation on sweep {
            running: root.running
            loops: Animation.Infinite

            NumberAnimation {
                from: 20
                to: 200
                duration: 1000
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                from: 200
                to: 20
                duration: 1000
                easing.type: Easing.InOutQuad
            }
        }
    }
}
