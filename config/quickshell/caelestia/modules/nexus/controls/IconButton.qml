import QtQuick
import qs.modules.nexus.fluent

ButtonBase {
    id: root

    property alias icon: label.text
    readonly property alias label: label
    property real iconSize: 16

    implicitWidth: 32
    implicitHeight: 32

    MaterialIcon {
        id: label

        anchors.centerIn: parent
        size: root.iconSize
        color: root.onColour
    }
}
