pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Caelestia.Components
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

    readonly property BluetoothDevice device: nState.selectedBtDevice
    readonly property bool connected: device?.state === BluetoothDeviceState.Connected
    readonly property bool loading: device?.state === BluetoothDeviceState.Connecting || device?.state === BluetoothDeviceState.Disconnecting

    readonly property string statusText: {
        if (!device)
            return "";
        if (connected && device.batteryAvailable)
            // TRANSLATORS: %1 = battery level, already formatted as a percentage
            return Es.trCtx("Connected • %1", "bluetooth device state with battery").arg(Strings.percentOne(device.battery));
        if (connected)
            return Es.trCtx("Connected", "bluetooth device state");
        return device.paired ? Es.trCtx("Paired", "bluetooth device state") : Es.trCtx("Not paired", "bluetooth device state");
    }

    onDeviceChanged: {
        // Auto close when device lost
        if (!device)
            nState.closeSubPage();
    }

    title: device?.name ?? Es.trCtx("Device", "unnamed bluetooth device")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: 4

        // Big buttons
        Card {
            Layout.bottomMargin: 12
            icon: Icons.getBluetoothIcon(root.device?.icon ?? "")
            label: root.device?.name ?? "Dispositivo"
            subtext: root.connected ? "Conectado" : "No conectado"

            LoadingIndicator {
                visible: root.loading
            }
            TextButton {
                disabled: root.loading
                type: root.connected ? TextButton.Tonal : TextButton.Filled
                text: root.connected ? "Desconectar" : "Conectar"
                onClicked: root.device.connected = !root.connected
            }
            TextButton {
                type: TextButton.Tonal
                text: "Quitar dispositivo"
                onClicked: {
                    root.device?.forget();
                    root.nState.closeSubPage();
                }
            }
        }

        // Connection group
        ToggleRow {
            verticalPadding: Tokens.padding.large
            first: true
            text: Es.trCtx("Trusted", "bluetooth device state")
            subtext: Es.tr("Allow this device to connect automatically")
            checked: root.device?.trusted ?? false
            onToggled: {
                if (root.device)
                    root.device.trusted = checked;
            }
        }

        ToggleRow {
            verticalPadding: Tokens.padding.large
            text: Es.trCtx("Blocked", "bluetooth device state")
            subtext: Es.tr("Prevent this device from connecting")
            checked: root.device?.blocked ?? false
            onToggled: {
                if (root.device)
                    root.device.blocked = checked;
            }
        }

        ToggleRow {
            verticalPadding: Tokens.padding.large
            last: true
            text: Es.tr("Wake allowed")
            subtext: Es.tr("Allow this device to wake the system")
            checked: root.device?.wakeAllowed ?? false
            onToggled: {
                if (root.device)
                    root.device.wakeAllowed = checked;
            }
        }

        // Information
        ConnectedRect {
            Layout.topMargin: Tokens.spacing.large - parent.spacing
            Layout.fillWidth: true
            implicitHeight: batteryLayout.implicitHeight + Tokens.padding.large * 2
            first: true

            ColumnLayout {
                id: batteryLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.small

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.medium

                    StyledText {
                        Layout.fillWidth: true
                        text: Es.tr("Battery")
                    }

                    StyledText {
                        text: root.device?.batteryAvailable ? Strings.percentOne(root.device.battery) : Es.trCtx("Unavailable", "bluetooth device state")
                        color: Fluent.palette.m3outline
                        font: Fluent.font(14)
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    active: root.device?.batteryAvailable ?? false
                    visible: active
                    asynchronous: true

                    sourceComponent: StyledProgressBar {
                        implicitHeight: Tokens.padding.medium
                        value: root.device.battery
                    }
                }
            }
        }

        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: addrLayout.implicitHeight + Tokens.padding.large * 2
            last: true

            RowLayout {
                id: addrLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                StyledText {
                    Layout.fillWidth: true
                    text: Es.trCtx("Address", "bluetooth MAC address")
                }

                StyledText {
                    text: root.device?.address ?? ""
                    color: Fluent.palette.m3outline
                    font: Fluent.font(14)
                }
            }
        }
    }
}
