pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components
import qs.modules.launcher
import qs.modules.launcher.services

// Un «Recomendado»: archivo reciente o, si faltan, una app frecuente
Win11Surface {
    id: root

    required property var modelData // { file } o { app }
    required property ScreenState screenState

    readonly property var file: modelData.file ?? null
    readonly property DesktopEntry app: modelData.app ?? null

    signal contextMenuRequested(app: DesktopEntry, sourceItem: Item, localX: real, localY: real)

    implicitWidth: 264
    implicitHeight: 56
    onClicked: {
        if (root.file)
            Win11Recent.open(root.file);
        else
            Apps.launch(root.app);
        root.screenState.launcher = false;
    }
    onRightClicked: (x, y) => {
        if (root.app)
            root.contextMenuRequested(root.app, root, x, y);
    }

    Item {
        id: icon

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32

        IconImage {
            anchors.fill: parent
            visible: photo.status !== Image.Ready
            source: root.file ? root.file.icon : Quickshell.iconPath(root.app?.icon, "application-x-executable")
        }

        ClippingRectangle {
            anchors.fill: parent
            radius: 3
            color: "transparent"
            visible: photo.status === Image.Ready

            Image {
                id: photo

                anchors.fill: parent
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(64, 64)
                source: root.file?.mime.startsWith("image/") ? `file://${encodeURI(root.file.path).replace(/#/g, "%23").replace(/\?/g, "%3F")}` : ""
            }
        }
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: root.file ? root.file.name : root.app?.name ?? ""
            color: Win11.text
            font: Win11.font(12)
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: root.file ? Win11.ago(root.file.date) : L10n.t("Usada con frecuencia")
            color: Win11.text2
            font: Win11.font(12)
            elide: Text.ElideRight
        }
    }
}
