pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Estado de la red. Caelestia solo pregunta a NetworkManager; si la lleva otro (systemd-networkd, iwd…) se
// mira por dónde sale el tráfico, y lo que necesita NetworkManager se muestra apagado.
Singleton {
    id: root

    readonly property var info: data.value ?? ({})
    readonly property bool known: data.value !== null
    readonly property bool managed: !known || info.gestor === "NetworkManager"
    readonly property string manager: info.gestor ?? ""
    readonly property string iface: info.def ?? ""

    readonly property bool wired: !!Nmcli.activeEthernet || (!managed && iface !== "" && !/^wl/.test(iface))
    readonly property bool wireless: !!Nmcli.active || (!managed && /^wl/.test(iface))
    readonly property bool online: wired || wireless
    readonly property string kind: wired ? "Ethernet" : wireless ? "Wi-Fi" : "Red"
    readonly property string name: Nmcli.activeEthernet ? Nmcli.activeEthernet.connection || "Ethernet" : Nmcli.active?.ssid ?? (online ? kind : "Sin conexión")

    function refresh(): void {
        data.reload();
    }

    Datos {
        id: data

        cmd: "red"
    }
}
