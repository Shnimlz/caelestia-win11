pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent
import qs.modules.taskmgr

PageBase {
    id: root

    readonly property var info: data.value ?? ({ lista: [] })
    readonly property bool editable: ["NetworkManager", "systemd-networkd"].includes(info.gestor)
    readonly property string helper: Quickshell.shellPath("modules/nexus/red.sh")
    property string result
    property string severity

    readonly property var servers: ({
            "1.1.1.1,1.0.0.1,2606:4700:4700::1111,2606:4700:4700::1001": "Cloudflare",
            "8.8.8.8,8.8.4.4,2001:4860:4860::8888,2001:4860:4860::8844": "Google",
            "9.9.9.9,149.112.112.112,2620:fe::fe,2620:fe::9": "Quad9",
            "94.140.14.14,94.140.15.15,2a10:50c0::ad1:ff,2a10:50c0::ad2:ff": "AdGuard"
        })

    function mask(cidr: string): string {
        const bits = Number(cidr.split("/")[1]);
        return [0, 8, 16, 24].map(s => 256 - 2 ** Math.max(0, Math.min(8, 8 - (bits - s)))).join(".");
    }

    function describe(a: var): string {
        const lines = [[L10n.t("Nombre"), a.name], [L10n.t("Descripción"), `${a.marca} ${a.modelo}`.trim()], [L10n.t("Controlador"), a.driver], [L10n.t("Dirección física (MAC)"), a.mac], [L10n.t("Estado"), a.portadora ? L10n.t("Conectado") : L10n.t("Sin conexión")], [L10n.t("Velocidad de vínculo"), a.vel ? `${a.vel} Mbps` : ""], ["IPv4", a.ip4.join(", ")], [L10n.t("Puerta de enlace"), a.gw4], ["IPv6", a.ip6.join(", ")], ["DNS", a.dns.join(", ")]];
        return lines.filter(l => l[1]).map(l => `${l[0]}:\t${l[1]}`).join("\n");
    }

    title: L10n.t("Configuración de red avanzada")

    Datos {
        id: data

        script: "modules/nexus/red.py"
        cmd: "adaptadores"
    }

    Timer {
        interval: 4000
        repeat: true
        running: root.visible && !apply.running
        onTriggered: data.reload()
    }

    Process {
        id: apply

        property string iface

        function go(iface: string, ...args): void {
            apply.iface = iface;
            root.result = "";
            exec(["pkexec", root.helper, ...args]);
        }

        onExited: code => {
            data.reload();
            Net.refresh();
            root.severity = code === 0 ? "success" : code === 3 ? "warning" : "error";
            root.result = code === 0 ? L10n.t("Los cambios se aplicaron.") : code === 3 ? L10n.t("Con esos datos no había conexión, así que se volvió a los anteriores.") : code === 126 || code === 127 ? L10n.t("No se cambió nada: se canceló la contraseña.") : L10n.t("No se pudo aplicar el cambio.");
        }
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.result !== ""
            severity: root.severity
            title: root.result
        }

        SectionHeader {
            first: true
            text: L10n.t("Adaptadores de red")
        }

        Repeater {
            model: ScriptModel {
                objectProp: "name"
                values: root.info.lista
            }

            Expander {
                id: nic

                required property var modelData
                readonly property var a: modelData
                readonly property bool main: a.name === root.info.principal

                icon: ({ wifi: "wifi", vpn: "vpn_key", virtual: "hub" })[a.tipo] ?? "lan"
                label: a.modelo ? `${({ wifi: "Wi-Fi", ethernet: L10n.t("Ethernet") })[a.tipo] ?? a.name} (${a.name})` : a.name
                subtext: [a.portadora || a.ip4.length ? L10n.t("Conectado") : a.arriba ? L10n.t("Sin conexión") : L10n.t("Deshabilitado"), a.vel ? `${a.vel} Mbps` : "", `${Medidor.bytes(a.rx)} ↓  ${Medidor.bytes(a.tx)} ↑`].filter(x => x).join("  •  ")
                trailing: [
                    TextButton {
                        visible: root.editable && (nic.a.tipo === "ethernet" || nic.a.tipo === "wifi")
                        type: TextButton.Tonal
                        disabled: apply.running
                        text: nic.a.arriba ? L10n.t("Deshabilitar") : L10n.t("Habilitar")
                        onClicked: {
                            if (nic.a.arriba && nic.main) {
                                off.iface = nic.a.name;
                                off.open = true;
                            } else {
                                apply.go(nic.a.name, "enlace", nic.a.name, nic.a.arriba ? "down" : "up");
                            }
                        }
                    }
                ]

                Card {
                    inner: true
                    visible: nic.a.tipo === "ethernet" || nic.a.tipo === "wifi"
                    label: L10n.t("Asignación de IP")
                    subtext: nic.a.dhcp || !nic.a.ip4.length ? L10n.t("Automática (DHCP)") : L10n.t("Manual")

                    TextButton {
                        type: TextButton.Tonal
                        disabled: !root.editable || apply.running
                        text: L10n.t("Editar")
                        onClicked: edit.show(nic.a, false)
                    }
                }
                Card {
                    inner: true
                    visible: nic.a.tipo === "ethernet" || nic.a.tipo === "wifi"
                    label: L10n.t("Asignación de servidor DNS")
                    subtext: `${nic.a.manual ? L10n.t("Manual") : L10n.t("Automática (DHCP)")}${nic.a.dot === "yes" ? `, ${L10n.t("cifrada")}` : nic.a.dot === "opportunistic" ? `, ${L10n.t("cifrada si se puede")}` : ""}`

                    TextButton {
                        type: TextButton.Tonal
                        disabled: !root.editable || apply.running
                        text: L10n.t("Editar")
                        onClicked: edit.show(nic.a, true)
                    }
                }

                Fact {
                    label: L10n.t("Dirección IPv4")
                    value: nic.a.ip4.map(i => i.split("/")[0]).join("\n")
                }
                Fact {
                    label: L10n.t("Máscara de subred")
                    value: nic.a.ip4.length ? root.mask(nic.a.ip4[0]) : ""
                }
                Fact {
                    label: L10n.t("Puerta de enlace")
                    value: [nic.a.gw4, nic.a.gw6].filter(x => x).join("\n")
                }
                Fact {
                    label: L10n.t("Servidores DNS")
                    value: nic.a.dns.join("\n")
                }
                Fact {
                    label: L10n.t("Dirección IPv6")
                    value: nic.a.ip6.map(i => i.split("/")[0]).join("\n")
                }
                Fact {
                    label: L10n.t("Dirección IPv6 local")
                    value: nic.a.local6
                }
                Fact {
                    label: L10n.t("Velocidad de vínculo")
                    value: nic.a.vel ? `${nic.a.vel} Mbps${nic.a.duplex === "full" ? ` (${L10n.t("dúplex completo")})` : nic.a.duplex === "half" ? ` (${L10n.t("semidúplex")})` : ""}` : ""
                }
                Fact {
                    label: L10n.t("Dirección física (MAC)")
                    value: nic.a.mac
                }
                Fact {
                    label: L10n.t("Fabricante")
                    value: nic.a.marca
                }
                Fact {
                    label: L10n.t("Descripción")
                    value: nic.a.modelo
                }
                Fact {
                    label: L10n.t("Controlador")
                    value: nic.a.driver
                }
                Fact {
                    label: "MTU"
                    value: String(nic.a.mtu)
                }
                Fact {
                    label: L10n.t("Paquetes con error")
                    value: nic.a.errores ? String(nic.a.errores) : ""
                }
                Card {
                    inner: true
                    label: L10n.t("Copiar las propiedades")

                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Copiar")
                        onClicked: Quickshell.execDetached(["wl-copy", "--", root.describe(nic.a)])
                    }
                }
            }
        }

        SectionHeader {
            text: L10n.t("Más configuraciones")
        }

        NavRow {
            icon: "troubleshoot"
            text: L10n.t("Diagnóstico de red")
            subtext: L10n.t("Comprueba el cable, el router, Internet y el DNS")
            onClicked: root.nState.openSubPage("red.diagnostico")
        }
        NavRow {
            icon: "device_hub"
            text: L10n.t("Conexiones activas")
            subtext: L10n.t("Qué programas usan la red y qué puertos están abiertos")
            onClicked: root.nState.openSubPage("red.conexiones")
        }
        NavRow {
            icon: "swap_horiz"
            text: "Proxy"
            subtext: L10n.t("Servidor intermediario para Ethernet y Wi-Fi")
            onClicked: root.nState.openSubPage("red.proxy")
        }
        NavRow {
            icon: "shield"
            text: "Firewall"
            subtext: L10n.t("Estado de la protección de red")
            onClicked: root.nState.open("privacy/seg.linux")
        }
        InfoRow {
            icon: "settings_ethernet"
            label: L10n.t("Gestor de red")
            value: root.info.gestor || "—"
        }
        Card {
            icon: "cleaning_services"
            label: L10n.t("Vaciar la caché de DNS")
            subtext: L10n.t("Útil si una página cambió de servidor y no abre")
            disabled: !root.info.resuelve

            TextButton {
                type: TextButton.Tonal
                disabled: !root.info.resuelve || apply.running
                text: L10n.t("Vaciar")
                onClicked: apply.go("", "vaciar-dns")
            }
        }
        Card {
            icon: "restart_alt"
            label: L10n.t("Restablecimiento de red")
            subtext: L10n.t("Reinicia los servicios de red. La conexión se corta unos segundos.")

            TextButton {
                type: TextButton.Tonal
                disabled: apply.running
                text: L10n.t("Restablecer ahora")
                onClicked: apply.go("", "reiniciar")
            }
        }
    }

    component Fact: InfoRow {
        inner: true
        visible: value !== ""
    }

    ContentDialog {
        id: off

        property string iface

        title: L10n.t("¿Deshabilitar %1?").arg(iface)
        message: L10n.t("Es el adaptador por el que sale tu conexión: te quedarás sin Internet hasta que lo vuelvas a habilitar.")
        acceptLabel: L10n.t("Deshabilitar")
        accentCancel: true
        onAccepted: apply.go(iface, "enlace", iface, "down")
    }

    // «Editar configuración de IP» / «Editar configuración de DNS»
    ContentDialog {
        id: edit

        property var nic: ({ ip4: [], dns: [] })
        property bool dnsOnly
        property string mode: "auto"
        property string address
        property string netmask
        property string gateway
        property string provider: "auto"
        property string custom
        property string dot: "no"
        readonly property var ipRe: /^((25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(25[0-5]|2[0-4]\d|1?\d?\d)$/
        readonly property int prefix: {
            if (/^\d{1,2}$/.test(netmask))
                return Number(netmask) <= 32 ? Number(netmask) : -1;
            if (!ipRe.test(netmask))
                return -1;
            const bits = netmask.split(".").map(n => Number(n).toString(2).padStart(8, "0")).join("");
            return /^1*0*$/.test(bits) ? bits.lastIndexOf("1") + 1 : -1;
        }
        readonly property string dns: provider === "auto" ? "auto" : provider === "custom" ? custom.trim().split(/[\s,;]+/).filter(x => x).join(",") : provider
        readonly property bool dnsValid: dns === "auto" || (dns !== "" && dns.split(",").every(d => ipRe.test(d) || /^[0-9a-f:]+$/i.test(d) && d.includes(":")))

        function show(a: var, forDns: bool): void {
            nic = a;
            dnsOnly = forDns;
            mode = a.dhcp || !a.ip4.length ? "auto" : "manual";
            address = a.ip4[0]?.split("/")[0] ?? "";
            netmask = a.ip4.length ? root.mask(a.ip4[0]) : "255.255.255.0";
            gateway = a.gw4;
            const known = Object.keys(root.servers).find(k => a.manual && a.dns.length && a.dns.every(d => k.split(",").includes(d)));
            provider = !a.manual || !a.dns.length ? "auto" : known ?? "custom";
            custom = a.dns.join(", ");
            dot = a.dot === "yes" ? "si" : a.dot === "opportunistic" ? "oportunista" : "no";
            open = true;
        }

        title: dnsOnly ? L10n.t("Editar configuración de DNS") : L10n.t("Editar configuración de IP")
        acceptLabel: L10n.t("Guardar")
        cancelLabel: L10n.t("Cancelar")
        acceptAllowed: dnsValid && (mode === "auto" || (ipRe.test(address) && prefix > 0 && (gateway === "" || ipRe.test(gateway))))
        onAccepted: apply.go(nic.name, "aplicar", nic.name, mode, mode === "manual" ? `${address}/${prefix}` : "", mode === "manual" ? gateway : "", dns, dot)
        content: ColumnLayout {
            spacing: 12

            ChoiceBox {
                visible: !edit.dnsOnly
                options: [{ text: L10n.t("Automática (DHCP)"), value: "auto" }, { text: L10n.t("Manual"), value: "manual" }]
                current: edit.mode
                onChosen: v => edit.mode = v
            }
            Field {
                visible: !edit.dnsOnly && edit.mode === "manual"
                label: L10n.t("Dirección IP")
                text: edit.address
                ok: edit.ipRe.test(edit.address)
                onEdited: t => edit.address = t
            }
            Field {
                visible: !edit.dnsOnly && edit.mode === "manual"
                label: L10n.t("Máscara de subred")
                text: edit.netmask
                ok: edit.prefix > 0
                onEdited: t => edit.netmask = t
            }
            Field {
                visible: !edit.dnsOnly && edit.mode === "manual"
                label: L10n.t("Puerta de enlace")
                text: edit.gateway
                ok: edit.gateway === "" || edit.ipRe.test(edit.gateway)
                onEdited: t => edit.gateway = t
            }

            ChoiceBox {
                visible: edit.dnsOnly
                options: [{ text: L10n.t("Automática (DHCP)"), value: "auto" }, ...Object.keys(root.servers).map(k => ({ text: root.servers[k], value: k })), { text: L10n.t("Otros servidores"), value: "custom" }]
                current: edit.provider
                onChosen: v => edit.provider = v
            }
            Field {
                visible: edit.dnsOnly && edit.provider === "custom"
                label: L10n.t("Servidores, separados por comas")
                text: edit.custom
                ok: edit.dnsValid
                onEdited: t => edit.custom = t
            }
            StyledText {
                visible: edit.dnsOnly && root.info.gestor === "systemd-networkd"
                text: L10n.t("DNS cifrado (DNS sobre TLS)")
                color: Fluent.text2
                font: Fluent.font(12)
            }
            ChoiceBox {
                visible: edit.dnsOnly && root.info.gestor === "systemd-networkd"
                options: [{ text: L10n.t("Desactivado"), value: "no" }, { text: L10n.t("Si el servidor lo admite"), value: "oportunista" }, { text: L10n.t("Solo cifrado"), value: "si" }]
                current: edit.dot
                onChosen: v => edit.dot = v
            }
            StyledText {
                Layout.fillWidth: true
                text: L10n.t("Te pedirá la contraseña. Si con estos datos se pierde la conexión, a los 15 segundos se vuelve a los de antes.")
                color: Fluent.text2
                font: Fluent.font(12)
                wrapMode: Text.WordWrap
            }
        }
    }

    component Field: ColumnLayout {
        id: field

        property string label
        property string text
        property bool ok

        signal edited(t: string)

        Layout.fillWidth: true
        spacing: 4

        StyledText {
            text: field.label
            font: Fluent.font(12)
        }
        TextFieldBase {
            Layout.fillWidth: true
            text: field.text
            isError: text !== "" && !field.ok
            onTextEdited: field.edited(text)
        }
    }
}
