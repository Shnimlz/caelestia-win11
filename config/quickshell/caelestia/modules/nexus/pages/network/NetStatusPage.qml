pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Configuración de red avanzada"

    Datos {
        id: data

        cmd: "red"
    }

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: "Adaptadores de red"
        }

        Repeater {
            model: data.value?.lista ?? []

            Expander {
                id: nic

                required property var modelData
                readonly property bool up: modelData.ip.length > 0

                icon: /^wl/.test(modelData.name) ? "wifi" : /^(tailscale|wg|tun|tap)/.test(modelData.name) ? "vpn_key" : /^(docker|br|veth|virbr)/.test(modelData.name) ? "hub" : "lan"
                label: modelData.name
                subtext: up ? "Conectado" : "Sin conexión"

                InfoRow {
                    inner: true
                    label: "Direcciones IP"
                    value: nic.modelData.ip.join("\n") || "—"
                }
                InfoRow {
                    inner: true
                    label: "Dirección física (MAC)"
                    value: nic.modelData.mac || "—"
                }
                InfoRow {
                    inner: true
                    label: "MTU"
                    value: nic.modelData.mtu
                }
            }
        }

        SectionHeader {
            text: "Más configuraciones"
        }

        InfoRow {
            icon: "router"
            label: "Puerta de enlace predeterminada"
            value: data.value?.gw || "—"
        }
        InfoRow {
            icon: "dns"
            label: "Servidores DNS"
            value: (data.value?.dns ?? []).join("\n") || "—"
        }
        InfoRow {
            icon: "settings_ethernet"
            label: "Gestor de red"
            value: data.value?.gestor || "—"
        }
        RowButton {
            visible: data.value?.gestor === "NetworkManager"
            icon: "terminal"
            text: "Editar conexiones"
            subtext: "Abre nmtui, el editor de NetworkManager, en la terminal"
            trailingIcon: "open_in_new"
            onClicked: Terminal.run("nmtui", "NetworkManager")
        }
    }
}
