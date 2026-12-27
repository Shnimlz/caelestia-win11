import QtQuick
import QtQuick.Effects
import qs.utils
import qs.modules.nexus.fluent

// Foto de la cuenta (~/.face) en círculo, o la silueta si no hay
Item {
    id: root

    property int size: 60
    property int version // súbelo para volver a leer la foto

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        id: circle

        anchors.fill: parent
        radius: width / 2
        color: Fluent.control
        border.width: pic.status === Image.Ready ? 0 : 1
        border.color: Fluent.controlStroke
        layer.enabled: true
    }

    MaterialIcon {
        anchors.centerIn: parent
        visible: pic.status !== Image.Ready
        text: "person"
        size: root.size * 0.5
        color: Fluent.text2
    }

    Image {
        id: pic

        anchors.fill: parent
        source: `file://${Paths.home}/.face?v=${root.version}`
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
    }

    Rectangle {
        id: mask

        anchors.fill: parent
        radius: width / 2
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: pic.status === Image.Ready
        source: pic
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
