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
    readonly property bool airplane: Net.managed && !Nmcli.wifiEnabled && !(Bluetooth.defaultAdapter?.enabled ?? false)

    title: "Red e Internet"

    Timer {
        running: root.visible
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: Net.refresh()
    }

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
                opacity: Net.online ? 1 : 0.35
            }

            Column {
                x: 96
                width: parent.width - x - (props.visible ? props.width + 16 : 0)
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: Net.name
                    font: Fluent.font(20, Font.DemiBold)
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    text: Net.online ? Net.managed ? "Conectado" : `Conectado por ${Net.iface}` : "No estás conectado a ninguna red"
                    color: Fluent.text2
                }
            }

            TextButton {
                id: props

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Net.online
                type: TextButton.Tonal
                text: "Propiedades"
                onClicked: {
                    if (!Net.managed) {
                        root.nState.openSubPage("red.estado");
                    } else if (root.wired) {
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

        InfoBar {
            Layout.bottomMargin: 8
            visible: !Net.managed
            title: Net.manager ? `Tu red la lleva ${Net.manager}` : "NetworkManager no está en marcha"
            message: "Desde aquí puedes ver la conexión, pero el Wi-Fi, la configuración de Ethernet y el modo avión necesitan NetworkManager."
        }

        SwitchNavRow {
            icon: "wifi"
            label: "Wi-Fi"
            disabled: !Net.managed
            switchDisabled: !Net.managed
            subtext: !Net.managed ? "Necesita NetworkManager" : Nmcli.wifiEnabled ? root.wifi ? `Conectado a ${root.wifi.ssid}` : "Conectarse, administrar redes conocidas" : "Desactivado"
            checked: Net.managed && Nmcli.wifiEnabled
            onToggled: v => Nmcli.enableWifi(v)
            onClicked: root.nState.openSubPage("red.wifi")
        }

        NavRow {
            visible: Nmcli.hasAvailableEthernet || (!Net.managed && Net.wired)
            icon: "lan"
            text: "Ethernet"
            subtext: !Net.managed ? `Conectado por ${Net.iface}. Dirección IP y DNS` : root.wired ? "Conectado. Dirección IP, DNS y uso de datos" : "Cable desconectado"
            onClicked: {
                if (!Net.managed) {
                    root.nState.openSubPage("red.estado");
                    return;
                }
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
            disabled: !Net.managed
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
