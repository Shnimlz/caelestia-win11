pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services

StyledRect {
    id: root

    required property Item bar
    required property var popouts
    required property int activeStatusCount

    readonly property var activeTrayItems: SystemTray.items.values.filter(
        i => i.status !== Status.Passive && !GlobalConfig.bar.tray.hiddenIcons.includes(i.id)
    )

    readonly property int totalCount: activeTrayItems.length + activeStatusCount
    readonly property bool hasOverflow: activeStatusCount > 4 || activeTrayItems.length > 0 || Hypr.capsLock || Hypr.numLock || Boolean(Hypr.kbLayout && Hypr.kbLayout.length > 0)
    readonly property bool isOpen: Boolean(popouts?.hasCurrent && popouts?.currentName === "statusoverflow")

    visible: hasOverflow
    implicitWidth: hasOverflow ? 32 : 0
    implicitHeight: 36
    radius: Tokens.rounding.small

    color: {
        if (isOpen)
            return Qt.alpha(Colours.tPalette.surfaceContainerHighest, 0.9);
        if (mouse.containsMouse)
            return Qt.alpha(Colours.palette.onSurface, 0.08);
        return Colours.tPalette.surfaceContainer;
    }

    Behavior on color {
        CAnim {}
    }

    MaterialIcon {
        id: chevronIcon

        anchors.centerIn: parent
        text: "expand_less"
        color: root.isOpen ? Colours.palette.primary : Colours.palette.onSurfaceVariant
        fontStyle: Tokens.font.icon.medium
        rotation: root.isOpen ? 180 : 0

        Behavior on rotation {
            Anim {
                type: Anim.FastSpatial
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!root.popouts || !root.bar)
                return;
            const st = ShellState.forActive();
            if (st)
                st.utilities = false;

            if (root.isOpen) {
                root.popouts.hasCurrent = false;
            } else {
                root.popouts.currentName = "statusoverflow";
                root.popouts.currentCenter = Qt.binding(() => root.mapToItem(root.bar, root.implicitWidth / 2, 0).x);
                root.popouts.hasCurrent = true;
            }
        }
    }
}
