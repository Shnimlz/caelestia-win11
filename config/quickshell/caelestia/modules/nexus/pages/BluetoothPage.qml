pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: adapter?.enabled ?? false

    title: Es.tr("Connected devices")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: 4

        ToggleRow {
            icon: "bluetooth"
            subtext: root.btEnabled ? `Visible como «${SysInfo.hostname}»` : ""
            disabled: !root.adapter
            first: true
            text: Es.tr("Bluetooth")
            font: Fluent.font(14)
            horizontalPadding: Tokens.padding.largeIncreased
            checked: root.btEnabled
            onToggled: {
                if (root.adapter)
                    root.adapter.enabled = checked;
            }
        }

        ItemList {
            id: savedList

            showList: root.btEnabled
            placeholderIcon: root.btEnabled ? "devices_other" : "bluetooth_disabled"
            placeholderText: root.btEnabled ? Es.tr("No saved devices") : Es.tr("Bluetooth disabled")

            model: ScriptModel {
                values: Bluetooth.devices.values.filter(d => d.paired || (d.connected && !d.pairing)).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name) || a.address.localeCompare(b.address))
            }

            delegate: StyledRect {
                id: device

                required property BluetoothDevice modelData
                readonly property bool connected: modelData && modelData.state === BluetoothDeviceState.Connected
                readonly property bool loading: modelData && (modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting)
                property real textOpacity: loading ? 0.5 : 1

                anchors.left: savedList.list.contentItem.left
                anchors.right: savedList.list.contentItem.right
                implicitHeight: deviceLayout.implicitHeight + deviceLayout.anchors.margins * 2
                radius: Tokens.rounding.extraSmall
                color: "transparent"

                Behavior on textOpacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                StateLayer {
                    disabled: device.loading
                    onClicked: {
                        if (!device.modelData || device.loading)
                            return;
                        device.modelData.connected = !device.connected;
                    }
                }

                RowLayout {
                    id: deviceLayout

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    anchors.leftMargin: Tokens.padding.largeIncreased
                    anchors.rightMargin: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.medium

                    StyledRect {
                        implicitWidth: implicitHeight
                        implicitHeight: deviceIcon.implicitHeight + Tokens.padding.small * 2
                        radius: Tokens.rounding.full
                        color: device.connected ? Fluent.palette.m3primary : Fluent.palette.m3secondaryContainer

                        MaterialIcon {
                            id: deviceIcon

                            anchors.centerIn: parent
                            text: Icons.getBluetoothIcon(device.modelData?.icon ?? "")
                            color: device.connected ? Fluent.palette.m3onPrimary : Fluent.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.medium
                            fill: device.connected ? 1 : 0
                            opacity: device.textOpacity

                            Behavior on fill {
                                Anim {}
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        opacity: device.textOpacity

                        StyledText {
                            Layout.fillWidth: true
                            text: device.modelData?.name ?? Es.trCtx("Unknown", "unknown bluetooth device")
                            font: Fluent.font(14)
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                const m = device.modelData;
                                if (!m)
                                    return "";
                                if (m.state === BluetoothDeviceState.Connecting)
                                    return Es.trCtx("Connecting...", "bluetooth device state");
                                if (m.state === BluetoothDeviceState.Disconnecting)
                                    return Es.trCtx("Disconnecting...", "bluetooth device state");
                                if (!device.connected)
                                    return Es.trCtx("Saved", "bluetooth device state");
                                if (m.batteryAvailable)
                                    // TRANSLATORS: %1 = battery level, already formatted as a percentage
                                    return Es.trCtx("Connected • %1", "bluetooth device state with battery").arg(Strings.percentOne(m.battery));
                                return Es.trCtx("Connected", "bluetooth device state");
                            }
                            color: Fluent.palette.m3outline
                            font: Fluent.font(12)
                            elide: Text.ElideRight
                            animate: true
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                        implicitWidth: height

                        AnimLoader {
                            anchors.centerIn: parent
                            sourceComp: device.loading ? loadingComp : btnComp

                            Component {
                                id: btnComp

                                IconButton {
                                    icon: "settings"
                                    type: IconButton.Text
                                    padding: Tokens.padding.small
                                    inactiveOnColour: device.connected ? Fluent.palette.m3primary : Fluent.palette.m3onSurfaceVariant
                                    label.fill: 0

                                    onClicked: {
                                        root.nState.selectedBtDevice = device.modelData;
                                        root.nState.openSubPage("bt.info"); // Per device info page
                                    }
                                }
                            }

                            Component {
                                id: loadingComp

                                LoadingIndicator {
                                    implicitSize: Math.round(Tokens.font.icon.medium.pointSize * 1.3)
                                }
                            }
                        }
                    }
                }
            }
        }

        RowButton {
            last: true
            icon: "add"
            text: Es.tr("Pair new device")
            disabled: !root.btEnabled
            onClicked: root.nState.openSubPage("bt.vincular")
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.large - parent.spacing

            first: true
            // TRANSLATORS: adjective: other devices can find this computer
            text: Es.trCtx("Discoverable", "bluetooth setting")
            subtext: Es.tr("Allow nearby devices to find this one")
            disabled: !root.btEnabled
            checked: root.adapter?.discoverable ?? false
            onToggled: {
                if (root.adapter)
                    root.adapter.discoverable = checked;
            }

            Behavior on opacity {
                Anim {}
            }
        }

        ToggleRow {
            last: true
            // TRANSLATORS: adjective: other devices are allowed to pair with this computer
            text: Es.trCtx("Pairable", "bluetooth setting")
            subtext: Es.tr("Allow nearby devices to pair with this one")
            disabled: !root.btEnabled
            checked: root.adapter?.pairable ?? false
            onToggled: {
                if (root.adapter)
                    root.adapter.pairable = checked;
            }

            Behavior on opacity {
                Anim {}
            }
        }

        SectionHeader {
            text: "Más dispositivos"
        }

        NavRow {
            icon: "mouse"
            text: "Mouse"
            subtext: "Velocidad del puntero, aceleración y desplazamiento"
            onClicked: root.nState.openSubPage("raton")
        }
        NavRow {
            icon: "keyboard"
            text: "Teclado"
            subtext: "Distribución, repetición y Bloq Num"
            onClicked: root.nState.open("language/hora.teclado")
        }
    }
}
