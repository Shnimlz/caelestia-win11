pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property string mode: data.value?.modo ?? "none"
    property string host
    property string port
    property string except
    property string url
    readonly property bool valid: /^[\w.:-]+$/.test(host) && Number(port) > 0 && Number(port) < 65536

    function save(mode: string): void {
        write.exec([Quickshell.shellPath("modules/nexus/proxy.sh"), "poner", mode, host, port, except, url]);
    }

    title: "Proxy"

    Datos {
        id: data

        script: "modules/nexus/proxy.sh"
        cmd: "leer"
        onLoaded: {
            root.host = value?.host ?? "";
            root.port = value?.puerto && value.puerto !== "0" ? value.puerto : "8080";
            root.except = value?.no || "localhost,127.0.0.1,::1";
            root.url = value?.url ?? "";
        }
    }

    Process {
        id: write

        onExited: data.reload()
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Usa un servidor proxy para las conexiones Ethernet o Wi-Fi. No se aplica a las conexiones VPN. Los programas de la terminal y algunos navegadores lo toman al volver a iniciar sesión.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }

        SectionHeader {
            first: true
            text: L10n.t("Configuración automática del proxy")
        }
        ToggleRow {
            icon: "description"
            text: L10n.t("Usar script de configuración")
            subtext: root.mode === "auto" ? root.url : L10n.t("La dirección que te dio tu empresa o escuela")
            disabled: root.mode !== "auto" && !/^(https?|file):\/\//.test(root.url)
            checked: root.mode === "auto"
            onToggled: root.save(checked ? "auto" : "none")
        }
        Card {
            icon: "link"
            label: L10n.t("Dirección del script")

            StyledTextField {
                Layout.preferredWidth: 340
                placeholderText: "https://…/proxy.pac"
                text: root.url
                onTextEdited: root.url = text
            }
        }

        SectionHeader {
            text: L10n.t("Configuración manual del proxy")
        }
        ToggleRow {
            icon: "swap_horiz"
            text: L10n.t("Usar un servidor proxy")
            disabled: root.mode !== "manual" && !root.valid
            checked: root.mode === "manual"
            onToggled: root.save(checked ? "manual" : "none")
        }
        Card {
            icon: "dns"
            label: L10n.t("Dirección y puerto")

            StyledTextField {
                Layout.preferredWidth: 240
                placeholderText: "proxy.ejemplo.com"
                text: root.host
                onTextEdited: root.host = text
            }
            StyledTextField {
                Layout.leftMargin: 8
                Layout.preferredWidth: 90
                text: root.port
                validate: /^\d{1,5}$/
                onTextEdited: root.port = text
            }
        }
        Card {
            icon: "block"
            label: L10n.t("No usar el proxy para")
            subtext: L10n.t("Separa las direcciones con comas")

            StyledTextField {
                Layout.preferredWidth: 340
                text: root.except
                onTextEdited: root.except = text
            }
        }
        TextButton {
            Layout.topMargin: 8
            visible: root.mode === "manual"
            text: L10n.t("Guardar")
            disabled: !root.valid || write.running
            onClicked: root.save("manual")
        }
    }
}
