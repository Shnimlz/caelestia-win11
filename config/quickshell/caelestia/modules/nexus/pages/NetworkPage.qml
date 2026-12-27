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

    title: L10n.t("Red e Internet")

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
                    text: Net.online ? Net.managed ? L10n.t("Conectado") : L10n.t("Conectado por %1").arg(Net.iface) : L10n.t("No estás conectado a ninguna red")
                    color: Fluent.text2
                }
            }

            TextButton {
                id: props

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Net.online
                type: TextButton.Tonal
                text: L10n.t("Propiedades")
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
            title: Net.manager ? L10n.t("Tu red la lleva %1").arg(Net.manager) : L10n.t("NetworkManager no está en marcha")
            message: L10n.t("Desde aquí puedes ver la conexión, pero el Wi-Fi, la configuración de Ethernet y el modo avión necesitan NetworkManager.")
        }

        SwitchNavRow {
            icon: "wifi"
            label: "Wi-Fi"
            disabled: !Net.managed
            switchDisabled: !Net.managed
            subtext: !Net.managed ? L10n.t("Necesita NetworkManager") : Nmcli.wifiEnabled ? root.wifi ? L10n.t("Conectado a %1").arg(root.wifi.ssid) : L10n.t("Conectarse, administrar redes conocidas") : L10n.t("Desactivado")
            checked: Net.managed && Nmcli.wifiEnabled
            onToggled: v => Nmcli.enableWifi(v)
            onClicked: root.nState.openSubPage("red.wifi")
        }

        NavRow {
            visible: Nmcli.hasAvailableEthernet || (!Net.managed && Net.wired)
            icon: "lan"
            text: L10n.t("Ethernet")
            subtext: !Net.managed ? L10n.t("Conectado por %1. Dirección IP y DNS").arg(Net.iface) : root.wired ? L10n.t("Conectado. Dirección IP, DNS y uso de datos") : L10n.t("Cable desconectado")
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
            subtext: VPN.connected ? L10n.t("Conectada: %1").arg(VPN.providerName) : VPN.providers.length > 0 ? L10n.t("Agregar, conectar y administrar") : L10n.t("No hay ninguna configurada")
            checked: VPN.connected
            switchDisabled: VPN.providers.length === 0 || VPN.connecting || VPN.disconnecting
            onToggled: VPN.toggle()
            onClicked: root.nState.openSubPage("red.vpn")
        }

        ToggleRow {
            icon: "flight"
            text: L10n.t("Modo avión")
            disabled: !Net.managed
            subtext: L10n.t("Apaga el Wi-Fi y el Bluetooth. El cable sigue funcionando.")
            checked: root.airplane
            onToggled: {
                Nmcli.enableWifi(!checked);
                if (Bluetooth.defaultAdapter)
                    Bluetooth.defaultAdapter.enabled = !checked;
            }
        }

        NavRow {
            icon: "settings_ethernet"
            text: L10n.t("Configuración de red avanzada")
            subtext: L10n.t("Adaptadores, direcciones y servidores DNS")
            onClicked: root.nState.openSubPage("red.estado")
        }
    }
}
