import QtQuick
import qs.modules.nexus.fluent

TextFieldBase {
    id: root

    readonly property alias searchIcon: glass
    readonly property alias clearIcon: clear
    readonly property var bg: background

    rightPadding: 36

    MaterialIcon {
        id: glass

        property font fontStyle

        anchors.right: parent.right
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.text
        text: "search"
        size: 16
        color: Fluent.text2
    }

    IconButton {
        id: clear

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: 28
        implicitHeight: 24
        visible: root.text
        type: IconButton.Text
        icon: "close"
        iconSize: 13
        onClicked: root.clear()
    }
}
