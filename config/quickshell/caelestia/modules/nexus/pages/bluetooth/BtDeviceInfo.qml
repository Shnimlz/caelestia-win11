pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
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
    readonly property PwNode output: connected && device?.address
        ? Audio.sinks.find(s => s.ready && s.audio && s.properties["api.bluez5.address"]?.toUpperCase() === device.address.toUpperCase()) ?? null
        : null
    readonly property bool isDefault: !!output && output === Audio.sink
    readonly property string codec: output?.properties["api.bluez5.codec"] ?? ""

    readonly property string statusText: {
        if (!device)
            return "";
        if (connected && device.batteryAvailable)
            // TRANSLATORS: %1 = battery level, already formatted as a percentage
            return Tr.trCtx("Connected • %1", "bluetooth device state with battery").arg(Strings.percentOne(device.battery));
        if (connected)
            return Tr.trCtx("Connected", "bluetooth device state");
        return device.paired ? Tr.trCtx("Paired", "bluetooth device state") : Tr.trCtx("Not paired", "bluetooth device state");
    }

    onDeviceChanged: {
        // Auto close when device lost
        if (!device)
            nState.closeSubPage();
    }

    title: device?.name ?? Tr.trCtx("Device", "unnamed bluetooth device")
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
            label: root.device?.name ?? L10n.t("Dispositivo")
            subtext: root.connected ? L10n.t("Conectado") : L10n.t("No conectado")

            BatteryGlyph {
                Layout.rightMargin: 8
                visible: root.connected && (root.device?.batteryAvailable ?? false)
                level: root.device?.battery ?? 0
            }
            LoadingIndicator {
                visible: root.loading
            }
            TextButton {
                disabled: root.loading
                type: root.connected ? TextButton.Tonal : TextButton.Filled
                text: root.connected ? L10n.t("Desconectar") : L10n.t("Conectar")
                onClicked: root.device.connected = !root.connected
            }
            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Quitar dispositivo")
                onClicked: {
                    root.device?.forget();
                    root.nState.closeSubPage();
                }
            }
        }

        VolumeCard {
            visible: !!root.output
            Layout.bottomMargin: 12
            label: root.isDefault ? L10n.t("Volumen del sistema") : L10n.t("Volumen")
            detail: root.codec ? L10n.t("Códec de audio · %1").arg(root.codec.toUpperCase().replace(/_/g, " ")) : ""
            icon: Icons.getVolumeIcon(value, muted)
            value: root.isDefault ? Audio.volume : Audio.getStreamVolume(root.output)
            valueLabel: Strings.percentOne(value)
            muted: root.isDefault ? Audio.muted : Audio.getStreamMuted(root.output)
            onMoved: v => root.isDefault ? Audio.setVolume(v) : Audio.setStreamVolume(root.output, v)
            onMuteClicked: Audio.setStreamMuted(root.output, !muted)
        }

        SoundCards {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            visible: root.connected && shown.length > 0
            address: root.device?.address ?? "-"
        }

        // Connection group
        ToggleRow {
            verticalPadding: Tokens.padding.large
            first: true
            text: Tr.trCtx("Trusted", "bluetooth device state")
            subtext: Tr.tr("Allow this device to connect automatically")
            checked: root.device?.trusted ?? false
            onToggled: {
                if (root.device)
                    root.device.trusted = checked;
            }
        }

        ToggleRow {
            verticalPadding: Tokens.padding.large
            text: Tr.trCtx("Blocked", "bluetooth device state")
            subtext: Tr.tr("Prevent this device from connecting")
            checked: root.device?.blocked ?? false
            onToggled: {
                if (root.device)
                    root.device.blocked = checked;
            }
        }

        ToggleRow {
            verticalPadding: Tokens.padding.large
            last: true
            text: Tr.tr("Wake allowed")
            subtext: Tr.tr("Allow this device to wake the system")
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
                        text: Tr.tr("Battery")
                    }

                    StyledText {
                        text: root.device?.batteryAvailable ? Strings.percentOne(root.device.battery) : Tr.trCtx("Unavailable", "bluetooth device state")
                        color: Fluent.palette.outline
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
                    text: Tr.trCtx("Address", "bluetooth MAC address")
                }

                StyledText {
                    text: root.device?.address ?? ""
                    color: Fluent.palette.outline
                    font: Fluent.font(14)
                }
            }
        }
    }
}
