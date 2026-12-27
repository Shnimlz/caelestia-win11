pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components.containers

// Capa a pantalla completa para menús y paneles que salen de la barra: un clic fuera los cierra
StyledWindow {
    id: root

    property bool open: true
    default property alias content: area.data
    readonly property alias area: area

    signal dismissed
    signal keyPressed(event: var)

    name: "win11-flyout"
    animType: StyledWindow.NoAnim
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: open ? null : none

    Region {
        id: none
    }

    MouseArea {
        id: area

        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        focus: true
        onPressed: root.dismissed()
        Keys.onPressed: event => root.keyPressed(event)
        Component.onCompleted: forceActiveFocus()
    }
}
