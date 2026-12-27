pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import M3Shapes
import Caelestia
import Caelestia.Components
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services

ClipRect {
    id: root

    required property ShellScreen screen
    required property bool fullscreen

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property bool onSpecial: !!Hypr.specialWorkspaceFor(monitor)
    readonly property int activeWsId: monitor?.activeWorkspace?.id ?? 1
    readonly property int shown: Math.max(1, Config.bar.workspaces.shown)

    readonly property var wsIds: {
        if (Config.bar.workspaces.showUnoccupied)
            return Array.from({
                length: shown
            }, (_, i) => i + 1);

        const allMonitors = !Config.bar.workspaces.perMonitor;
        const ignoredTags = GlobalConfig.bar.workspaces.ignoredTags;
        const workspaces = Hypr.workspaces.values.filter(w => w.id > 0 && (allMonitors || w.monitor === root.monitor) && (w.id === activeWsId || w.toplevels.values.some(t => !Hypr.isToplevelIgnored(t, ignoredTags))));
        const currentIdx = workspaces.findIndex(w => w.id === activeWsId);
        if (currentIdx < 0)
            return [activeWsId];

        const end = CUtils.clamp(currentIdx + 1, Math.min(shown, workspaces.length), workspaces.length);
        const start = Math.max(0, end - shown);

        return workspaces.slice(start, end).map(w => w.id);
    }

    readonly property int groupOffset: {
        if (!Config.bar.workspaces.showUnoccupied)
            return 0;
        return Math.floor((activeWsId - 1) / shown) * shown;
    }

    readonly property int activeWsIdx: {
        const targetId = activeWsId;
        if (!Config.bar.workspaces.showUnoccupied)
            return Math.max(0, wsIds.indexOf(targetId));
        return Math.max(0, (targetId - 1) % shown);
    }

    implicitHeight: 36
    implicitWidth: wsRow.implicitWidth + Tokens.padding.small * 2

    color: Colours.tPalette.surfaceContainer
    radius: Tokens.rounding.full

    Behavior on implicitWidth {
        Anim {
            type: Anim.FastSpatial
        }
    }

    // Active Workspace Sliding Pill Indicator (Horizontal)
    StyledRect {
        id: activePill

        readonly property Item activeItem: wsRepeater.count > root.activeWsIdx ? wsRepeater.itemAt(root.activeWsIdx) : null

        visible: Config.bar.workspaces.activeIndicator && activeItem !== null
        anchors.verticalCenter: parent.verticalCenter
        x: (activeItem ? wsRow.x + activeItem.x : Tokens.padding.small)
        implicitWidth: activeItem ? activeItem.width : 28
        implicitHeight: 28
        radius: Tokens.rounding.full
        color: Colours.palette.primary

        Behavior on x {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        Behavior on implicitWidth {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
    }

    Row {
        id: wsRow

        anchors.centerIn: parent
        spacing: Tokens.spacing.extraSmall

        Repeater {
            id: wsRepeater

            model: ScriptModel {
                values: root.wsIds
            }

            delegate: Item {
                id: wsItem

                required property int modelData
                required property int index

                readonly property int ws: Config.bar.workspaces.showUnoccupied ? root.groupOffset + index + 1 : modelData
                readonly property bool focused: root.activeWsId === ws
                readonly property list<HyprlandToplevel> toplevels: Hypr.toplevelsForWs(ws, GlobalConfig.bar.workspaces.ignoredTags)
                readonly property bool isOccupied: toplevels.length > 0
                readonly property list<int> focusedShapeList: [MaterialShape.Slanted, MaterialShape.Oval, MaterialShape.Pill, MaterialShape.Diamond, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.Sunny, MaterialShape.Cookie4Sided, MaterialShape.Cookie6Sided, MaterialShape.Cookie9Sided, MaterialShape.Clover4Leaf, MaterialShape.SoftBurst]

                implicitWidth: 28
                implicitHeight: 28

                onFocusedChanged: {
                    if (focused)
                        mShape.shape = focusedShapeList[Math.floor(Math.random() * focusedShapeList.length)];
                    else
                        mShape.shape = Qt.binding(() => wsItem.isOccupied ? MaterialShape.Square : MaterialShape.Circle);
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.activeWsId !== wsItem.ws)
                            Hypr.focusWorkspace(wsItem.ws);
                        else
                            Hypr.toggleSpecial("special");
                    }
                }

                MaterialShape {
                    id: mShape

                    anchors.centerIn: parent
                    implicitSize: 24
                    shape: wsItem.focused ? MaterialShape.Cookie6Sided : (wsItem.isOccupied ? MaterialShape.Square : MaterialShape.Circle)
                    color: wsItem.focused ? Colours.palette.onPrimary : (wsItem.isOccupied ? Colours.palette.onSurface : Colours.layer(Colours.palette.outlineVariant, 2))
                    scale: wsItem.focused ? 0.68 : (wsItem.isOccupied ? 0.36 : 0.25)

                    animationEasing: Tokens.anim.expressiveDefaultSpatial
                    animationDuration: Tokens.anim.durations.expressiveDefaultSpatial * Tokens.anim.durations.scale

                    Behavior on color {
                        CAnim {}
                    }

                    Behavior on scale {
                        Anim {}
                    }
                }
            }
        }
    }
}
