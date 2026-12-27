pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components
import qs.modules.launcher
import qs.modules.launcher.services

Win11Surface {
    id: root

    required property DesktopEntry modelData
    required property ScreenState screenState

    signal contextMenuRequested(app: DesktopEntry, sourceItem: Item, localX: real, localY: real)

    width: 96
    height: 84
    onClicked: {
        Apps.launch(root.modelData);
        root.screenState.launcher = false;
    }
    onRightClicked: (x, y) => root.contextMenuRequested(root.modelData, root, x, y)

    IconImage {
        id: icon

        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        implicitSize: 32
        source: Quickshell.iconPath(root.modelData?.icon, "application-x-executable")
        scale: root.down ? 0.86 : 1

        Behavior on scale {
            NumberAnimation {
                duration: root.down ? 80 : 260
                easing.type: root.down ? Easing.OutQuad : Easing.OutBack
                easing.overshoot: 2.5
            }
        }
    }

    Text {
        anchors.top: icon.bottom
        anchors.topMargin: 6
        x: 5
        width: parent.width - 10
        text: root.modelData?.name ?? ""
        color: Win11.text
        font: Win11.font(12)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        maximumLineCount: 2
        lineHeight: 0.88
    }
}
