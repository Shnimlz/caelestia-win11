import QtQuick
import qs.modules.nexus.fluent

ButtonBase {
    id: root

    property alias text: label.text
    readonly property alias label: label
    property real minWidth: 0

    implicitWidth: Math.max(minWidth, Math.ceil(label.implicitWidth) + 24)
    implicitHeight: Fluent.controlHeight

    StyledText {
        id: label

        anchors.centerIn: parent
        color: root.onColour
        font: Fluent.font(14)
    }
}
