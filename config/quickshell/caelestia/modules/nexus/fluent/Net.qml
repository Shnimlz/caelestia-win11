pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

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
    readonly property string icon: wired ? "lan" : Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : wireless ? "wifi" : "public_off"
    readonly property string kind: wired ? L10n.t("Ethernet") : wireless ? "Wi-Fi" : L10n.t("Red")
    readonly property string name: Nmcli.activeEthernet ? Nmcli.activeEthernet.connection || L10n.t("Ethernet") : Nmcli.active?.ssid ?? (online ? kind : L10n.t("Sin conexión"))

    function refresh(): void {
        data.reload();
    }

    // El kernel avisa de cada cambio de enlace o de ruta; varios seguidos cuentan como uno
    Process {
        running: true
        command: ["ip", "-o", "monitor", "link", "route"]
        stdout: SplitParser {
            onRead: settle.restart()
        }
    }

    Timer {
        id: settle

        interval: 600
        onTriggered: data.reload()
    }

    Datos {
        id: data

        cmd: "red"
    }
}
