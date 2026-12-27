import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Caelestia.Multimedia
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Miniatura de fondo: esquinas de 4 px y marco de énfasis al pasar por encima o si es la elegida
Item {
    id: root

    property alias source: img.source
    property alias text: label.text
    property int radius: Fluent.radius
    property real imgHeight: width * 0.62
    property bool fillLabel: true
    property bool selected

    signal clicked

    Layout.fillWidth: true
    implicitHeight: root.imgHeight + (label.text ? 24 : 0)

    Item {
        id: frame

        width: parent.width
        height: root.imgHeight

        Rectangle {
            id: mask

            anchors.fill: parent
            radius: Fluent.radius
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
                color: Fluent.solid
            }

            LoadingIndicator {
                anchors.centerIn: parent
                visible: !img.ready
                implicitSize: 24
            }

            Visual {
                id: img

                anchors.fill: parent
                playing: mouse.containsMouse
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: root.selected ? -3 : 0
            radius: root.selected ? 6 : Fluent.radius
            color: "transparent"
            border.width: root.selected || mouse.containsMouse ? 2 : 1
            border.color: root.selected ? Fluent.accent : mouse.containsMouse ? Fluent.strongStroke : Fluent.controlStroke
        }
    }

    StyledText {
        id: label

        anchors.bottom: parent.bottom
        width: parent.width
        color: Fluent.text2
        font: Fluent.font(12)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
