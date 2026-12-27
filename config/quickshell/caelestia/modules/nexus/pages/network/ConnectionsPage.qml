pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent
import qs.modules.taskmgr

PageBase {
    id: root

    property string query
    property string kind: "todas"
    readonly property var ports: ({ 22: "SSH", 53: "DNS", 67: "DHCP", 68: "DHCP", 80: "HTTP", 123: "NTP", 443: "HTTPS", 546: "DHCPv6", 631: L10n.t("Impresión"), 853: "DNS/TLS", 1714: "KDE Connect", 3000: L10n.t("Servidor web"), 5353: "mDNS", 5355: "LLMNR", 8080: "HTTP", 27036: "Steam", 41641: "Tailscale" })
    readonly property var groups: {
        const q = query.toLowerCase();
        const g = {};
        for (const c of data.value ?? []) {
            if (kind === "escucha" && c.estado !== "escucha" || kind === "salida" && c.estado === "escucha")
                continue;
            const name = c.nombre || (c.uid < 1000 ? L10n.t("Servicios del sistema") : "?");
            if (q && !`${name} ${c.rip} ${c.puerto} ${c.rpuerto}`.toLowerCase().includes(q))
                continue;
            (g[name] = g[name] ?? []).push(c);
        }
        return Object.keys(g).sort((a, b) => a.localeCompare(b)).map(n => ({ name: n, list: g[n], exposed: g[n].some(c => c.estado === "escucha" && !c.local) }));
    }

    title: L10n.t("Conexiones activas")

    Datos {
        id: data

        script: "modules/nexus/red.py"
        cmd: "conexiones"
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.visible
        onTriggered: data.reload()
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Los programas que «aceptan conexiones» pueden recibirlas desde otros equipos de tu red, salvo que el firewall las corte.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            SearchBar {
                Layout.preferredWidth: 300
                placeholderText: L10n.t("Buscar programa, dirección o puerto")
                onTextChanged: root.query = text
            }
            Item {
                Layout.fillWidth: true
            }
            ChoiceBox {
                options: [{ text: L10n.t("Todas"), value: "todas" }, { text: L10n.t("Conectadas"), value: "salida" }, { text: L10n.t("Puertos abiertos"), value: "escucha" }]
                current: root.kind
                onChosen: v => root.kind = v
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "name"
                values: root.groups
            }

            Expander {
                id: app

                required property var modelData

                icon: "apps"
                image: {
                    const e = DesktopEntries.heuristicLookup(modelData.name);
                    return e?.icon ? Quickshell.iconPath(e.icon, "application-x-executable") : "";
                }
                label: modelData.name
                subtext: [L10n.n(modelData.list.reduce((a, c) => a + c.n, 0), "%1 conexión", "%1 conexiones"), modelData.exposed ? L10n.t("acepta conexiones de la red") : ""].filter(x => x).join("  •  ")

                Repeater {
                    model: app.modelData.list

                    InfoRow {
                        required property var modelData
                        readonly property bool listens: modelData.estado === "escucha"
                        readonly property int port: listens ? modelData.puerto : modelData.rpuerto

                        inner: true
                        label: listens ? L10n.t("Puerto %1").arg(port) : modelData.rip
                        subtext: listens ? modelData.local ? L10n.t("Solo este equipo") : L10n.t("Acepta conexiones de la red") : modelData.estado === "abriendo" ? L10n.t("Conectando…") : ""
                        value: `${modelData.proto} ${root.ports[port] ?? port}${modelData.n > 1 ? `  ×${modelData.n}` : ""}`
                    }
                }
            }
        }

        StyledText {
            visible: data.value !== null && root.groups.length === 0
            text: L10n.t("No hay conexiones que coincidan")
            color: Fluent.text2
        }
    }
}
