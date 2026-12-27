pragma ComponentBehavior: Bound

import "popouts" as BarPopouts
import "components"
import "components/workspaces"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.State
import Caelestia.Scheme
import qs.components
import qs.services

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen
    property var barWrapper: null
    readonly property int hPadding: Tokens.padding.large

    function closeTray(): void {
    }

    function itemContainsX(item: Item, x: real): bool {
        if (!item || !item.visible || item.width <= 0)
            return false;
        const pos = item.mapToItem(root, 0, 0);
        return x >= pos.x && x <= pos.x + item.width;
    }

    function isInUtilitiesZone(x: real): bool {
        return itemContainsX(utilitiesBtn, x);
    }

    function checkPopout(x: real): void {
        if (!popouts.hasCurrent)
            return;

        // If a status icon popout is already open, allow sliding across the visible status icons
        const statusPopoutNames = ["network", "bluetooth", "battery", "audio", "kblayout", "lockstatus"];
        if (itemContainsX(statusIconsWidget, x) && statusPopoutNames.includes(popouts.currentName)) {
            const items = statusIconsWidget.items;
            const localX = mapToItem(items, x, 0).x;
            const icon = statusIconsWidget.iconAtLocalX(localX);
            if (icon && icon.name) {
                popouts.currentName = icon.name;
                popouts.currentCenter = Qt.binding(() => icon.mapToItem(root, icon.implicitWidth / 2, 0).x);
                popouts.hasCurrent = true;
            }
            return;
        }
    }

    function handleWheel(x: real, angleDelta: point): void {
        if (itemContainsX(workspacesWidget, x) && Config.bar.scrollActions.workspaces) {
            const mon = Hypr.monitorFor(screen);
            const specialWs = Hypr.specialWorkspaceFor(mon);
            if (specialWs)
                Hypr.toggleSpecial(specialWs.name);
            else if (angleDelta.y < 0 || mon?.activeWorkspace?.id > 1)
                Hypr.focusWorkspace(angleDelta.y > 0 ? "r-1" : "r+1");
        } else if (x > width * 0.65 && Config.bar.scrollActions.volume) {
            if (angleDelta.y > 0)
                Audio.incrementVolume();
            else if (angleDelta.y < 0)
                Audio.decrementVolume();
        } else if (Config.bar.scrollActions.brightness) {
            const monitor = Brightness.getMonitorForScreen(screen);
            if (angleDelta.y > 0 && monitor)
                monitor.setBrightness(monitor.brightness + GlobalConfig.services.brightnessIncrement);
            else if (angleDelta.y < 0 && monitor)
                monitor.setBrightness(monitor.brightness - GlobalConfig.services.brightnessIncrement);
        }
    }

    // Mostrar escritorio: quedarse encima lo deja ver (Peek), clic salta a un escritorio vacío
    MouseArea {
        id: showDesktop

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 12
        visible: Hooks.hasFunction("aero.desktop")
        hoverEnabled: true
        onContainsMouseChanged: {
            if (!containsMouse)
                Hooks.call("aero.unpeek");
        }
        onClicked: Hooks.call("aero.desktop")

        Timer {
            interval: 400
            running: showDesktop.containsMouse && !showDesktop.pressed
            onTriggered: Hooks.call("aero.peek", [null])
        }

        Rectangle {
            anchors.right: parent.right
            width: parent.containsMouse ? parent.width : 5
            height: parent.height
            color: Qt.alpha(Colours.palette.onSurface, parent.containsMouse ? 0.14 : 0.05)

            Behavior on width {
                Anim {
                    type: Anim.FastSpatial
                }
            }
            Behavior on color {
                CAnim {}
            }

            Rectangle {
                width: 1
                height: parent.height
                color: Qt.alpha(Colours.palette.onSurface, 0.22)
            }
        }
    }

    // LEFT SECTION: Workspaces + Active Window
    RowLayout {
        id: leftRow

        anchors.left: parent.left
        anchors.leftMargin: root.hPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        Workspaces {
            id: workspacesWidget

            objectName: "taskbarWorkspaces"
            Layout.alignment: Qt.AlignVCenter
            screen: root.screen
            fullscreen: root.fullscreen
        }

        ActiveWindow {
            id: activeWinWidget

            objectName: "taskbarActiveWindow"
            Layout.alignment: Qt.AlignVCenter
            bar: root
            monitor: Brightness.getMonitorForScreen(root.screen)
        }
    }

    // CENTER SECTION: Windows 11 Start Button + Pinned & Running Apps Dock
    RowLayout {
        id: centerRow

        anchors.centerIn: parent
        spacing: 6

        OsIcon {
            id: startButton

            objectName: "taskbarLogo"
            Layout.alignment: Qt.AlignVCenter
        }

        StyledRect {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 1
            implicitHeight: 20
            color: Qt.alpha(Colours.palette.outlineVariant, 0.35)
        }

        TaskbarApps {
            id: taskbarApps

            objectName: "taskbarApps"
            Layout.alignment: Qt.AlignVCenter
            bar: root
            barWrapper: root.barWrapper
            popouts: root.popouts
        }
    }

    // RIGHT SECTION: System Tray + Status Icons + Utilities/KeepAwake Button + Two-Line Clock + Power
    RowLayout {
        id: rightRow

        anchors.right: parent.right
        anchors.rightMargin: root.hPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        Tray {
            id: trayWidget

            objectName: "taskbarTray"
            Layout.alignment: Qt.AlignVCenter
            bar: root
            popouts: root.popouts
            activeStatusCount: statusIconsWidget.activeCount
        }

        StatusIcons {
            id: statusIconsWidget

            objectName: "taskbarStatusIcons"
            Layout.alignment: Qt.AlignVCenter
            bar: root
            popouts: root.popouts
        }

        // Quick Utilities & Keep Awake (IdleInhibitor) Button
        StyledRect {
            id: utilitiesBtn

            objectName: "taskbarUtilitiesButton"
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 34
            implicitHeight: 34
            radius: Tokens.rounding.small
            color: {
                if (root.screenState.utilities || RuntimeState.inhibitIdle)
                    return Qt.alpha(Colours.tPalette.surfaceContainerHighest, 0.85);
                if (utilMouse.containsMouse)
                    return Qt.alpha(Colours.palette.onSurface, 0.08);
                return Colours.tPalette.surfaceContainer;
            }

            Behavior on color {
                CAnim {}
            }

            MouseArea {
                id: utilMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => {
                    root.popouts.hasCurrent = false;
                    if (event.button === Qt.RightButton)
                        RuntimeState.inhibitIdle = !RuntimeState.inhibitIdle;
                    else
                        root.screenState.utilities = !root.screenState.utilities;
                }
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: "coffee"
                fill: RuntimeState.inhibitIdle ? 1 : 0
                color: RuntimeState.inhibitIdle || root.screenState.utilities ? Colours.palette.primary : Colours.palette.onSurface
                fontStyle: Tokens.font.icon.medium
            }

            StyledRect {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: RuntimeState.inhibitIdle ? 14 : (root.screenState.utilities ? 8 : 0)
                implicitHeight: 3
                radius: 1.5
                color: Colours.palette.primary
                visible: RuntimeState.inhibitIdle || root.screenState.utilities

                Behavior on implicitWidth {
                    Anim {
                        type: Anim.FastSpatial
                    }
                }
            }
        }

        Clock {
            id: clockWidget

            objectName: "taskbarClock"
            Layout.alignment: Qt.AlignVCenter
        }

        Power {
            id: powerWidget

            objectName: "taskbarPowerButton"
            Layout.alignment: Qt.AlignVCenter
            screenState: root.screenState
        }
    }
}
