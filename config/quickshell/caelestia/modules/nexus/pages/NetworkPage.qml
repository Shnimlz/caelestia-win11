pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var wired: Nmcli.activeEthernet
    readonly property var wifi: Nmcli.active
    readonly property bool online: !!wired || !!wifi
    readonly property bool airplane: !Nmcli.wifiEnabled && !(Bluetooth.defaultAdapter?.enabled ?? false)

    title: "Red e Internet"

    PageColumn {
        page: root

        // Estado de la conexión
        Item {
            Layout.fillWidth: true
            Layout.bottomMargin: 20
            implicitHeight: 88

            Image {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 72
                height: 72
                sourceSize: Qt.size(144, 144)
                source: Qt.resolvedUrl("../icons/network.svg")
                opacity: root.online ? 1 : 0.35
            }

            Column {
                x: 96
                width: parent.width - x - (props.visible ? props.width + 16 : 0)
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: root.wired ? root.wired.connection || "Ethernet" : root.wifi?.ssid ?? "Sin conexión"
                    font: Fluent.font(20, Font.DemiBold)
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    text: root.online ? "Conectado, seguro" : "No estás conectado a ninguna red"
                    color: Fluent.text2
                }
            }

            TextButton {
                id: props

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.online
                type: TextButton.Tonal
                text: "Propiedades"
                onClicked: {
                    if (root.wired) {
                        root.nState.selectedEthernetInterface = root.wired.iface ?? root.wired.interface ?? "";
                        root.nState.openSubPage("red.ethernet");
                    } else {
                        root.nState.selectedNetworkSsid = root.wifi.ssid;
                        root.nState.networkDetailsFromSaved = false;
                        root.nState.openSubPage("red.detalle");
                    }
                }
            }
        }

        SwitchNavRow {
            icon: "wifi"
            label: "Wi-Fi"
            subtext: Nmcli.wifiEnabled ? root.wifi ? `Conectado a ${root.wifi.ssid}` : "Conectarse, administrar redes conocidas" : "Desactivado"
            checked: Nmcli.wifiEnabled
            onToggled: v => Nmcli.enableWifi(v)
            onClicked: root.nState.openSubPage("red.wifi")
        }

        NavRow {
            visible: Nmcli.hasAvailableEthernet
            icon: "lan"
            text: "Ethernet"
            subtext: root.wired ? "Conectado. Dirección IP, DNS y uso de datos" : "Cable desconectado"
            onClicked: {
                const dev = root.wired ?? Nmcli.ethernetDevices.find(d => d.state !== "unavailable");
                root.nState.selectedEthernetInterface = dev?.iface ?? dev?.interface ?? "";
                root.nState.openSubPage("red.ethernet");
            }
        }

        SwitchNavRow {
            icon: "vpn_key"
            label: "VPN"
            subtext: VPN.connected ? `Conectada: ${VPN.providerName}` : VPN.providers.length > 0 ? "Agregar, conectar y administrar" : "No hay ninguna configurada"
            checked: VPN.connected
            switchDisabled: VPN.providers.length === 0 || VPN.connecting || VPN.disconnecting
            onToggled: VPN.toggle()
            onClicked: root.nState.openSubPage("red.vpn")
        }

        ToggleRow {
            icon: "flight"
            text: "Modo avión"
            subtext: "Apaga el Wi-Fi y el Bluetooth. El cable sigue funcionando."
            checked: root.airplane
            onToggled: {
                Nmcli.enableWifi(!checked);
                if (Bluetooth.defaultAdapter)
                    Bluetooth.defaultAdapter.enabled = !checked;
            }
        }

        NavRow {
            icon: "settings_ethernet"
            text: "Configuración de red avanzada"
            subtext: "Adaptadores, direcciones y servidores DNS"
            onClicked: root.nState.openSubPage("red.estado")
        }
    }
}
