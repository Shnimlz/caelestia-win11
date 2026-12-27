pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Cortafuegos (ufw): arriba lo que casi todos necesitan; abajo, reglas a mano
PageBase {
    id: root

    readonly property var s: admin.value
    readonly property var rules: s?.reglas ?? []

    // Lo que suele hacer falta abrir en casa. Solo entra desde la red local.
    readonly property var presets: [
        { nota: "KDE Connect", icon: "smartphone", label: L10n.t("KDE Connect y GSConnect"), text: L10n.t("Enlazar el teléfono"), puertos: ["1714:1764"] },
        { nota: "Samba", icon: "folder_shared", label: L10n.t("Carpetas compartidas (Samba)"), text: L10n.t("Que otros equipos vean las tuyas"), puertos: ["137:138/udp", "139/tcp", "445/tcp"] },
        { nota: "Impresoras", icon: "print", label: L10n.t("Impresoras y equipos de la red"), text: L10n.t("Encontrarlos solos (mDNS) y compartir la tuya"), puertos: ["5353/udp", "631/tcp"] },
        { nota: "Steam", icon: "sports_esports", label: L10n.t("Steam en casa"), text: L10n.t("Remote Play y copiar juegos entre equipos"), puertos: ["27031:27036/udp", "27036:27037/tcp", "27040/tcp"] },
        { nota: "Sunshine", icon: "cast", label: "Sunshine / Moonlight", text: L10n.t("Transmitir la pantalla y los juegos"), puertos: ["47984:47990/tcp", "48010/tcp", "47998:48000/udp"] },
        { nota: "Syncthing", icon: "sync", label: "Syncthing", text: L10n.t("Sincronizar carpetas"), puertos: ["22000", "21027/udp"] },
        { nota: "Minecraft", icon: "deployed_code", label: L10n.t("Servidor de Minecraft"), text: L10n.t("Que entren jugadores de tu red"), puertos: ["25565/tcp", "19132/udp"] }
    ]

    function verb(a: string): string {
        return ({ allow: L10n.t("Permitir"), deny: L10n.t("Bloquear"), reject: L10n.t("Rechazar"), limit: L10n.t("Limitar intentos") })[a] ?? a;
    }

    title: L10n.t("Cortafuegos")

    Admin {
        id: admin

        script: "modules/nexus/seguridad.py"
        first: ({ que: "cortafuegos" })
    }

    ContentDialog {
        id: add

        property string port
        property string from
        property string note
        property string act: "allow"
        property string proto: ""
        property string dir: "in"
        property string scope: "local"

        title: L10n.t("Nueva regla")
        acceptLabel: L10n.t("Agregar")
        acceptAllowed: /^\d{1,5}(:\d{1,5})?$/.test(port) && (scope !== "ip" || from !== "")
        onOpenChanged: port = from = note = ""
        onAccepted: admin.send({ que: "regla", accion: act, sentido: dir, puertos: [port + (proto ? `/${proto}` : "")], desde: scope === "ip" ? from : scope === "local" ? "local" : "", nota: note })
        content: ColumnLayout {
            spacing: 10

            RowLayout {
                ChoiceBox {
                    options: ["allow", "deny", "reject", "limit"].map(v => ({ text: root.verb(v), value: v }))
                    current: add.act
                    onChosen: v => add.act = v
                }
                ChoiceBox {
                    options: [{ text: L10n.t("Entrada"), value: "in" }, { text: L10n.t("Salida"), value: "out" }]
                    current: add.dir
                    onChosen: v => add.dir = v
                }
                ChoiceBox {
                    options: [{ text: "TCP y UDP", value: "" }, { text: "TCP", value: "tcp" }, { text: "UDP", value: "udp" }]
                    current: add.proto
                    onChosen: v => add.proto = v
                }
            }
            StyledTextField {
                Layout.fillWidth: true
                placeholderText: L10n.t("Puerto o rango, como 8080 o 6000:6010")
                onTextChanged: add.port = text.trim()
            }
            ChoiceBox {
                options: [{ text: L10n.t("Solo mi red local"), value: "local" }, { text: L10n.t("Cualquier dirección"), value: "" }, { text: L10n.t("Una dirección o red"), value: "ip" }]
                current: add.scope
                onChosen: v => add.scope = v
            }
            StyledTextField {
                Layout.fillWidth: true
                visible: add.scope === "ip"
                placeholderText: "192.168.1.20, 10.0.0.0/8…"
                onTextChanged: add.from = text.trim()
            }
            StyledTextField {
                Layout.fillWidth: true
                placeholderText: L10n.t("Para qué es (opcional)")
                onTextChanged: add.note = text
            }
        }
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: admin.error !== ""
            severity: "error"
            title: L10n.t("No se pudo cambiar")
            message: ({
                    "puerto": L10n.t("Ese puerto no es válido."),
                    "direccion": L10n.t("Esa dirección no es válida."),
                    "sin-red": L10n.t("No estás en ninguna red local.")
                })[admin.error] ?? admin.error
        }

        Card {
            visible: !root.s
            icon: "admin_panel_settings"
            label: L10n.t("Ver y cambiar el cortafuegos")
            subtext: L10n.t("Se pide la contraseña una vez y vale mientras esta página siga abierta.")

            TextButton {
                disabled: admin.running
                text: L10n.t("Continuar")
                onClicked: admin.start()
            }
        }
        InfoBar {
            visible: root.s?.hay === false
            severity: "warning"
            title: L10n.t("Hace falta ufw")
            action: L10n.t("Instalar")
            onClicked: Paquetes.start("instalar", ["ufw"])
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.s?.hay ?? false
            enabled: !admin.busy
            spacing: 4

            ToggleRow {
                icon: "shield"
                text: L10n.t("Cortafuegos")
                subtext: !root.s?.activo ? L10n.t("Apagado: puede entrar cualquier conexión") : root.s.entrada === "allow" ? L10n.t("Encendido, pero deja entrar todo") : L10n.t("Bloquea lo que llega sin que lo hayas pedido. Navegar y descargar siguen igual.")
                checked: root.s?.activo ?? false
                onToggled: admin.send({ que: "encender", valor: checked })
            }
            InfoBar {
                visible: !!root.s?.activo && root.s.entrada === "allow"
                severity: "warning"
                title: L10n.t("Ahora mismo no protege")
                message: L10n.t("Está encendido, pero acepta todas las conexiones que llegan.")
                action: L10n.t("Bloquear")
                onClicked: admin.send({ que: "politica", sentido: "incoming", valor: "deny" })
            }

            SectionHeader {
                text: L10n.t("Permitir desde mi red local")
            }

            Repeater {
                model: root.presets

                ToggleRow {
                    required property var modelData
                    readonly property var mine: root.rules.filter(r => r.nota === modelData.nota)

                    icon: modelData.icon
                    text: modelData.label
                    subtext: modelData.text
                    checked: mine.length > 0
                    onToggled: checked ? admin.send({ que: "regla", accion: "allow", puertos: modelData.puertos, desde: "local", nota: modelData.nota }) : admin.send({ que: "borrar", textos: mine.map(r => r.texto) })
                }
            }

            SectionHeader {
                text: L10n.t("Avanzado")
            }

            ChoiceRow {
                icon: "login"
                label: L10n.t("Conexiones que llegan")
                options: ["deny", "reject", "allow"].map(v => ({ text: root.verb(v), value: v }))
                current: root.s?.entrada
                onChosen: v => admin.send({ que: "politica", sentido: "incoming", valor: v })
            }
            ChoiceRow {
                icon: "logout"
                label: L10n.t("Conexiones que salen")
                subtext: L10n.t("Si las bloqueas, tendrás que permitir una a una las que uses, también la web")
                options: ["allow", "deny", "reject"].map(v => ({ text: root.verb(v), value: v }))
                current: root.s?.salida
                onChosen: v => admin.send({ que: "politica", sentido: "outgoing", valor: v })
            }
            ChoiceRow {
                icon: "article"
                label: L10n.t("Registro")
                subtext: L10n.t("Lo que se bloquea sale en el Visor de eventos")
                options: [{ text: L10n.t("Desactivado"), value: "off" }, { text: L10n.t("Bajo"), value: "low" }, { text: L10n.t("Medio"), value: "medium" }, { text: L10n.t("Alto"), value: "high" }]
                current: root.s?.registro
                onChosen: v => admin.send({ que: "registro", valor: v })
            }

            Expander {
                icon: "rule"
                label: L10n.t("Reglas")
                subtext: L10n.n(root.rules.length, "%1 regla", "%1 reglas")
                open: true
                trailing: [
                    TextButton {
                        text: L10n.t("Nueva regla")
                        onClicked: add.open = true
                    }
                ]

                Repeater {
                    model: root.rules

                    Card {
                        id: rule

                        required property var modelData

                        inner: true
                        label: `${root.verb(modelData.accion)}  •  ${modelData.puerto || modelData.texto}${modelData.proto ? ` ${modelData.proto.toUpperCase()}` : ""}`
                        subtext: [modelData.sale ? L10n.t("Salida") : L10n.t("Entrada"), modelData.desde ? L10n.t("desde %1").arg(modelData.desde) : L10n.t("desde cualquier sitio"), modelData.nota].filter(x => x).join("  •  ")

                        IconButton {
                            type: IconButton.Text
                            icon: "delete"
                            onClicked: admin.send({ que: "borrar", textos: [rule.modelData.texto] })
                        }
                    }
                }
            }
        }
    }
}
