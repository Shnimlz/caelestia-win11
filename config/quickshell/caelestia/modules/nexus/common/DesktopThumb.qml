import QtQuick
import QtQuick.Effects
import Caelestia.Scheme
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Miniatura del escritorio: fondo, una ventana y la barra de tareas, con los colores actuales
Item {
    id: root

    property string wallpaper: Wallpapers.current
    property color window: Fluent.mica
    property color accent: Fluent.accent
    property bool showWindow: true
    readonly property real u: width / 130

    Rectangle {
        id: mask

        anchors.fill: parent
        radius: 6
        visible: false
        layer.enabled: true
    }

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.tint(root.window, Qt.alpha(root.accent, 0.45))
                }
                GradientStop {
                    position: 1
                    color: root.window
                }
            }
        }

        Image {
            anchors.fill: parent
            source: /\.(png|jpe?g|webp|gif|bmp|avif|jxl)$/i.test(root.wallpaper) ? `file://${root.wallpaper}` : ""
            sourceSize.width: 400
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }

        Rectangle {
            visible: root.showWindow
            anchors.right: parent.right
            anchors.rightMargin: 12 * root.u
            y: parent.height * 0.18
            width: parent.width * 0.42
            height: parent.height * 0.52
            radius: 3 * root.u
            color: Qt.alpha(root.window, 0.95)

            Rectangle {
                x: 6 * root.u
                y: 8 * root.u
                width: parent.width * 0.5
                height: 3 * root.u
                radius: height / 2
                color: Fluent.text2
                opacity: 0.6
            }

            Rectangle {
                x: 6 * root.u
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6 * root.u
                width: 16 * root.u
                height: 6 * root.u
                radius: 2 * root.u
                color: root.accent
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: Math.max(5, parent.height * 0.09)
            color: Qt.alpha(root.window, 0.92)

            Row {
                anchors.centerIn: parent
                spacing: 2.500 * root.u

                Repeater {
                    model: 5

                    Rectangle {
                        required property int index

                        width: 3.500 * root.u
                        height: width
                        radius: width * 0.25
                        color: index === 0 ? root.accent : Fluent.text3
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: "transparent"
        border.width: 1
        border.color: Fluent.controlStroke
    }
}
