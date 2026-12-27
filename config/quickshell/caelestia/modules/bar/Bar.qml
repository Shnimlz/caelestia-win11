pragma ComponentBehavior: Bound

import "popouts" as BarPopouts
import "components"
import "components/workspaces"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.modules.win11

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
        return false;
    }

    function checkPopout(x: real): void {
        if (!popouts.hasCurrent)
            return;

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

    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: 12
        z: -1
        acceptedButtons: Qt.RightButton
        onClicked: event => TaskbarMenu.show(root.screen, mapToItem(null, event.x, 0).x)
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

    // Derecha, como en Windows 11: bandeja, red y volumen (configuración rápida), reloj y campana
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
            activeStatusCount: 0
        }

        StatusIcons {
            id: statusIconsWidget

            objectName: "taskbarStatusIcons"
            Layout.alignment: Qt.AlignVCenter
            bar: root
            popouts: root.popouts
        }

        Clock {
            id: clockWidget

            objectName: "taskbarClock"
            Layout.alignment: Qt.AlignVCenter
        }

        Bell {
            objectName: "taskbarBell"
            Layout.alignment: Qt.AlignVCenter
            screenState: root.screenState
        }
    }
}
