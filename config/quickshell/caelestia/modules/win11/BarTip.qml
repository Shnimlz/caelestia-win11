pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components.containers
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Descripción que sale sobre un botón de la barra al dejar quieto el ratón
Singleton {
    id: root

    property Item target: null
    property var text: null // función: se vuelve a preguntar mientras está a la vista
    property bool shown
    readonly property string content: shown ? text?.() ?? "" : ""

    function set(item: Item, f: var): void {
        shown = false;
        target = item;
        text = f;
        if (item)
            delay.restart();
        else
            delay.stop();
    }

    Timer {
        id: delay

        interval: 600
        onTriggered: root.shown = root.target !== null
    }

    LazyLoader {
        active: root.shown && root.target !== null

        StyledWindow {
            screen: root.target?.QsWindow.window?.screen ?? Quickshell.screens[0]
            name: "win11-tip"
            anchors.left: true
            anchors.bottom: true
            margins.left: Math.max(4, Math.min(screen.width - implicitWidth - 4, (root.target?.mapToItem(null, root.target.width / 2, 0).x ?? 0) - implicitWidth / 2))
            margins.bottom: 60
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            implicitWidth: label.implicitWidth + 20
            implicitHeight: label.implicitHeight + 12
            mask: Region {}

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Fluent.flyout
                border.width: 1
                border.color: Fluent.flyoutStroke

                StyledText {
                    id: label

                    anchors.centerIn: parent
                    text: root.content
                    font: Fluent.font(12)
                }
            }
        }
    }
}
