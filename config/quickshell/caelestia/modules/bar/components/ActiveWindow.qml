pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

StyledRect {
    id: root

    required property var bar
    required property Brightness.Monitor monitor
    property color colour: Colours.palette.primary

    readonly property string windowTitle: {
        const title = Hypr.activeToplevel?.title;
        if (!title)
            return Tr.trCtx("Desktop", "shown when no window is focused");
        if (Config.bar.activeWindow.compact) {
            const parts = title.split(/\s+[\-\u2013\u2014]\s+/);
            if (parts.length > 1)
                return parts[parts.length - 1].trim();
        }
        return title;
    }

    readonly property int maxWidth: 200

    clip: true
    implicitHeight: 34
    implicitWidth: Math.min(maxWidth, row.implicitWidth + 16)
    radius: Tokens.rounding.small
    color: mouse.containsMouse ? Qt.alpha(Colours.palette.onSurface, 0.08) : "transparent"

    Behavior on color {
        CAnim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.FastSpatial
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const popouts = root.bar.popouts;
            if (popouts.hasCurrent && popouts.currentName === "activewindow") {
                popouts.hasCurrent = false;
            } else {
                popouts.currentName = "activewindow";
                popouts.currentCenter = root.mapToItem(root.bar, root.implicitWidth / 2, 0).x;
                popouts.hasCurrent = true;
            }
        }
    }

    RowLayout {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 8
        spacing: 6

        MaterialIcon {
            id: icon

            Layout.alignment: Qt.AlignVCenter
            animate: true
            text: Icons.getAppCategoryIcon(Hypr.activeToplevel?.lastIpcObject.class, "desktop_windows")
            color: root.colour
            fontStyle: Tokens.font.icon.small
        }

        StyledText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.windowTitle
            font: Tokens.font.label.medium
            color: Colours.palette.onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }
}
