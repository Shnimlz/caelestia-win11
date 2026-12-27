import QtQuick
import qs.modules.nexus.fluent

ButtonBase {
    id: root

    property alias icon: iconLabel.text
    property alias text: label.text
    property alias spacing: row.spacing
    readonly property alias iconLabel: iconLabel
    readonly property alias label: label

    implicitWidth: Math.ceil(row.implicitWidth) + 24
    implicitHeight: Fluent.controlHeight

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 8

        MaterialIcon {
            id: iconLabel

            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: root.onColour
        }

        StyledText {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            color: root.onColour
            font: Fluent.font(14)
        }
    }
}
