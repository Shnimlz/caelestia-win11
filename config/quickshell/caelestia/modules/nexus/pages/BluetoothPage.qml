pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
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

    title: Tr.tr("Connected devices")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: 4

        ToggleRow {
            icon: "bluetooth"
            subtext: root.btEnabled ? L10n.t("Visible como «%1»").arg(SysInfo.hostname) : ""
            disabled: !root.adapter
            first: true
            text: Tr.tr("Bluetooth")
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
            placeholderText: root.btEnabled ? Tr.tr("No saved devices") : Tr.tr("Bluetooth disabled")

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
                        color: device.connected ? Fluent.palette.primary : Fluent.palette.secondaryContainer

                        MaterialIcon {
                            id: deviceIcon

                            anchors.centerIn: parent
                            text: Icons.getBluetoothIcon(device.modelData?.icon ?? "")
                            color: device.connected ? Fluent.palette.onPrimary : Fluent.palette.onSecondaryContainer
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
                            text: device.modelData?.name ?? Tr.trCtx("Unknown", "unknown bluetooth device")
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
                                    return Tr.trCtx("Connecting...", "bluetooth device state");
                                if (m.state === BluetoothDeviceState.Disconnecting)
                                    return Tr.trCtx("Disconnecting...", "bluetooth device state");
                                if (!device.connected)
                                    return Tr.trCtx("Saved", "bluetooth device state");
                                return Tr.trCtx("Connected", "bluetooth device state");
                            }
                            color: Fluent.palette.outline
                            font: Fluent.font(12)
                            elide: Text.ElideRight
                            animate: true
                        }
                    }

                    BatteryGlyph {
                        visible: device.connected && (device.modelData?.batteryAvailable ?? false)
                        level: device.modelData?.battery ?? 0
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
                                    inactiveOnColour: device.connected ? Fluent.palette.primary : Fluent.palette.onSurfaceVariant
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
            text: Tr.tr("Pair new device")
            disabled: !root.btEnabled
            onClicked: root.nState.openSubPage("bt.vincular")
        }

        // La batería de unos audífonos llega por el perfil de llamadas (HFP). Si WirePlumber lo tiene
        // apagado, el sonido va igual de bien pero no hay forma de saberla.
        InfoBar {
            Layout.topMargin: 12
            visible: hfp.value?.apagado === true && Bluetooth.devices.values.some(d => d.connected && !d.batteryAvailable && /^audio/.test(d.icon ?? ""))
            title: L10n.t("Tus audífonos no pueden decir su batería")
            message: L10n.t("El modo de llamadas (HFP) está apagado en WirePlumber, y es por donde la informan. Al encenderlo, el sonido se corta un momento; la calidad no cambia y el micrófono solo se usa si lo eliges.")
            action: L10n.t("Encender")
            onClicked: hfpWrite.exec([Quickshell.shellPath("modules/nexus/bateria-bt.sh"), "encender"])
        }
        ToggleRow {
            Layout.topMargin: 4
            visible: hfp.value?.nuestro === true
            icon: "battery_horiz_075"
            text: L10n.t("Mostrar la batería de los audífonos")
            subtext: L10n.t("Mantiene encendido el modo de llamadas (HFP)")
            checked: true
            onToggled: hfpWrite.exec([Quickshell.shellPath("modules/nexus/bateria-bt.sh"), "apagar"])
        }

        Datos {
            id: hfp

            script: "modules/nexus/bateria-bt.sh"
            cmd: "estado"
        }
        Process {
            id: hfpWrite

            onExited: hfp.reload()
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.large - parent.spacing

            first: true
            // TRANSLATORS: adjective: other devices can find this computer
            text: Tr.trCtx("Discoverable", "bluetooth setting")
            subtext: Tr.tr("Allow nearby devices to find this one")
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
            text: Tr.trCtx("Pairable", "bluetooth setting")
            subtext: Tr.tr("Allow nearby devices to pair with this one")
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
            text: L10n.t("Más dispositivos")
        }

        NavRow {
            icon: "print"
            text: L10n.t("Impresoras y escáneres")
            subtext: L10n.t("Preferencias, cola de impresión y equipos de la red")
            onClicked: root.nState.openSubPage("impresoras")
        }
        NavRow {
            icon: "developer_board"
            text: L10n.t("Administrador de dispositivos")
            subtext: L10n.t("Todo el hardware del equipo y sus controladores")
            onClicked: root.nState.openSubPage("dispositivos")
        }
        NavRow {
            icon: "mouse"
            text: L10n.t("Mouse")
            subtext: L10n.t("Velocidad del puntero, aceleración y desplazamiento")
            onClicked: root.nState.openSubPage("raton")
        }
        NavRow {
            icon: "keyboard"
            text: L10n.t("Teclado")
            subtext: L10n.t("Distribución, repetición y Bloq Num")
            onClicked: root.nState.open("language/hora.teclado")
        }
    }
}
