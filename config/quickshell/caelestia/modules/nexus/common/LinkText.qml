import QtQuick
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// HyperlinkButton
StyledText {
    id: root

    signal clicked

    color: mouse.pressed ? Fluent.accentPressed : mouse.containsMouse ? Fluent.accentHover : Fluent.accent
    topPadding: 3
    bottomPadding: 3

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
