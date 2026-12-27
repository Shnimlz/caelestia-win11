pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.effects
import qs.services
import qs.utils

Item {
    id: root

    required property var popouts

    property string hoveredTitle: L10n.t("Bandeja de sistema y estado")

    readonly property var trayItems: SystemTray.items.values.filter(
        i => i.status !== Status.Passive && !GlobalConfig.bar.tray.hiddenIcons.includes(i.id)
    )

    readonly property var statusItems: {
        const list = [];
        if (Hypr.capsLock) {
            list.push({
                id: "lockstatus",
                icon: "keyboard_capslock_badge",
                label: L10n.t("Bloq Mayús activado"),
                popout: "lockstatus",
                active: true
            });
        }
        if (Hypr.numLock) {
            list.push({
                id: "lockstatus_num",
                icon: "looks_one",
                label: L10n.t("Bloq Num activado"),
                popout: "lockstatus",
                active: true
            });
        }
        list.push({
            id: "audio",
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted),
            label: Audio.muted ? L10n.t("Audio: Silenciado") : L10n.t("Audio: %1%").arg(Math.round(Audio.volume * 100)),
            popout: "audio",
            active: !Audio.muted
        });
        list.push({
            id: "network",
            icon: Nmcli.activeEthernet ? "cable" : (Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : "wifi_off"),
            label: Nmcli.activeEthernet ? L10n.t("Red: Ethernet conectada") : (Nmcli.active ? `Wi-Fi: ${Nmcli.active.ssid}` : L10n.t("Red: Desconectado")),
            popout: "network",
            active: Boolean(Nmcli.activeEthernet || Nmcli.active)
        });
        list.push({
            id: "bluetooth",
            icon: !Bluetooth.defaultAdapter?.enabled ? "bluetooth_disabled" : (Bluetooth.devices.values.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"),
            label: !Bluetooth.defaultAdapter?.enabled ? L10n.t("Bluetooth: Apagado") : L10n.t("Bluetooth: Encendido"),
            popout: "bluetooth",
            active: Boolean(Bluetooth.defaultAdapter?.enabled)
        });
        const battIcon = !UPower.displayDevice.isLaptopBattery
            ? (PowerProfiles.profile === PowerProfile.PowerSaver ? "energy_savings_leaf" : (PowerProfiles.profile === PowerProfile.Performance ? "rocket_launch" : "balance"))
            : Icons.getBatteryIcon(UPower.displayDevice.percentage, [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(UPower.displayDevice.state));
        list.push({
            id: "battery",
            icon: battIcon,
            label: !UPower.displayDevice.isLaptopBattery ? L10n.t("Modo de energía") : L10n.t("Batería: %1%").arg(Math.round(UPower.displayDevice.percentage * 100)),
            popout: "battery",
            active: true
        });
        if (Hypr.kbLayout && Hypr.kbLayout.length > 0) {
            list.push({
                id: "kblayout",
                icon: "keyboard",
                textBadge: Hypr.kbLayout,
                label: L10n.t("Teclado: %1").arg(Hypr.kbLayout),
                popout: "kblayout",
                active: false
            });
        }
        return list;
    }

    implicitWidth: mainLayout.implicitWidth + 16
    implicitHeight: mainLayout.implicitHeight + 16

    ColumnLayout {
        id: mainLayout

        anchors.centerIn: parent
        spacing: 8

        // System Tray Apps Section (if any active background tray apps exist)
        GridLayout {
            id: trayGrid

            visible: root.trayItems.length > 0
            Layout.alignment: Qt.AlignHCenter
            columns: Math.min(4, Math.max(1, root.trayItems.length))
            rowSpacing: 6
            columnSpacing: 6

            Repeater {
                model: ScriptModel {
                    values: root.trayItems
                }

                StyledRect {
                    id: trayTile

                    required property SystemTrayItem modelData
                    required property int index

                    implicitWidth: 40
                    implicitHeight: 40
                    radius: Tokens.rounding.small
                    color: trayTileMouse.containsMouse ? Qt.alpha(Colours.palette.onSurface, 0.1) : Qt.alpha(Colours.tPalette.surfaceContainerHigh, 0.5)

                    Behavior on color {
                        CAnim {}
                    }

                    ColouredIcon {
                        anchors.centerIn: parent
                        implicitWidth: 20
                        implicitHeight: 20
                        source: Icons.getTrayIcon(trayTile.modelData.id, trayTile.modelData.icon)
                        colour: Colours.palette.secondary
                        layer.enabled: Config.bar.tray.recolour
                    }

                    MouseArea {
                        id: trayTileMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: root.hoveredTitle = trayTile.modelData.title || trayTile.modelData.tooltipTitle || trayTile.modelData.id || L10n.t("Aplicación en bandeja")
                        onExited: root.hoveredTitle = L10n.t("Bandeja de sistema y estado")
                        onClicked: event => {
                            if (event.button === Qt.LeftButton) {
                                trayTile.modelData.activate();
                                root.popouts.hasCurrent = false;
                            } else {
                                if (trayTile.modelData.hasMenu) {
                                    root.popouts.currentName = `traymenu${trayTile.index}`;
                                } else {
                                    trayTile.modelData.secondaryActivate();
                                    root.popouts.hasCurrent = false;
                                }
                            }
                        }
                    }
                }
            }
        }

        // Subtle divider when both System Tray apps and Status Icons are present
        StyledRect {
            visible: root.trayItems.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            implicitHeight: 1
            color: Qt.alpha(Colours.palette.outlineVariant, 0.3)
        }

        // Status Icons Grid inside the Windows 11 "^" Box
        GridLayout {
            id: statusGrid

            Layout.alignment: Qt.AlignHCenter
            columns: Math.min(4, Math.max(3, root.statusItems.length))
            rowSpacing: 6
            columnSpacing: 6

            Repeater {
                model: root.statusItems

                StyledRect {
                    id: statusTile

                    required property var modelData

                    implicitWidth: 42
                    implicitHeight: 42
                    radius: Tokens.rounding.small
                    color: {
                        if (statusTileMouse.containsMouse)
                            return Qt.alpha(Colours.palette.primary, 0.18);
                        if (modelData.active)
                            return Qt.alpha(Colours.tPalette.surfaceContainerHighest, 0.75);
                        return Qt.alpha(Colours.tPalette.surfaceContainerHigh, 0.45);
                    }

                    Behavior on color {
                        CAnim {}
                    }

                    Loader {
                        anchors.centerIn: parent
                        sourceComponent: statusTile.modelData.textBadge ? badgeComp : iconComp
                    }

                    Component {
                        id: iconComp

                        MaterialIcon {
                            text: statusTile.modelData.icon ?? "info"
                            color: statusTile.modelData.active ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                            fontStyle: Tokens.font.icon.medium
                            fill: statusTile.modelData.active ? 1 : 0
                        }
                    }

                    Component {
                        id: badgeComp

                        StyledText {
                            width: 36
                            text: statusTile.modelData.textBadge ?? ""
                            color: Colours.palette.secondary
                            font: Tokens.font.mono.small
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 8
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: statusTileMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.hoveredTitle = statusTile.modelData.label
                        onExited: root.hoveredTitle = L10n.t("Bandeja de sistema y estado")
                        onClicked: {
                            if (statusTile.modelData.popout) {
                                root.popouts.currentName = statusTile.modelData.popout;
                                root.popouts.hasCurrent = true;
                            }
                        }
                    }
                }
            }
        }

        // Clean status caption bar at the bottom of the box
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: 190
            text: root.hoveredTitle
            font: Tokens.font.label.small
            color: Colours.palette.onSurfaceVariant
            elide: Text.ElideRight
        }
    }
}
