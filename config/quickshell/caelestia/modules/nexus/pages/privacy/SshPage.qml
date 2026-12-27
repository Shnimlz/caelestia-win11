pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Entrar en este equipo desde otro: encender el servidor, llaves y seguridad, en ese orden
PageBase {
    id: root

    readonly property var s: admin.value
    readonly property var entry: keys.value?.entran ?? []
    readonly property string command: `ssh ${s?.puerto && s.puerto !== 22 ? `-p ${s.puerto} ` : ""}${SysInfo.user}@${address}`
    property string address: "…"

    function save(patch: var): void {
        admin.send(Object.assign({ que: "ssh_poner", puerto: s.puerto, clave: s.clave, root: s.root, solo: s.solo !== "" }, patch));
    }

    title: L10n.t("Acceso remoto (SSH)")

    Admin {
        id: admin

        script: "modules/nexus/seguridad.py"
        first: ({ que: "ssh" })
    }
    Datos {
        id: keys

        script: "modules/nexus/llaves.sh"
        cmd: "lista"
    }
    Process {
        running: true
        command: ["sh", "-c", "ip -j -4 route get 1.1.1.1 2>/dev/null | jq -r '.[0].prefsrc // empty'"]
        stdout: StdioCollector {
            onStreamFinished: root.address = text.trim() || "…"
        }
    }
    Process {
        id: act

        property bool failed

        function go(...args): void {
            exec([Quickshell.shellPath("modules/nexus/llaves.sh"), ...args]);
        }

        onExited: code => {
            failed = code !== 0;
            keys.reload();
            if (root.s)
                admin.send({ que: "ssh" });
        }
    }

    ContentDialog {
        id: add

        property string text

        title: L10n.t("Agregar una llave")
        message: L10n.t("Pega la llave pública del otro equipo (empieza por ssh-ed25519 o ssh-rsa), o escribe un usuario de GitHub para usar las suyas.")
        acceptLabel: L10n.t("Agregar")
        acceptAllowed: text.trim() !== ""
        onAccepted: /\s/.test(text.trim()) ? act.go("agregar", text.trim()) : act.go("github", text.trim().replace(/^@/, ""))
        content: StyledTextField {
            placeholderText: "ssh-ed25519 AAAA…"
            onTextChanged: add.text = text
        }
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: admin.error !== "" || act.failed
            severity: "error"
            title: act.failed ? L10n.t("Esa llave no es válida, o ese usuario no tiene ninguna.") : L10n.t("No se pudo cambiar")
            message: act.failed ? "" : ({
                    "sin-llave": L10n.t("Agrega antes una llave: sin contraseña y sin llaves no podría entrar nadie."),
                    "puerto": L10n.t("Ese puerto no es válido."),
                    "otro-archivo": L10n.t("Otro archivo de /etc/ssh fija el puerto y manda más que este.")
                })[admin.error] ?? admin.error
        }

        Card {
            visible: !root.s
            icon: "admin_panel_settings"
            label: L10n.t("Ver y cambiar el servidor SSH")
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
            title: L10n.t("Hace falta OpenSSH")
            action: L10n.t("Instalar")
            onClicked: Paquetes.start("instalar", ["openssh"])
        }

        ToggleRow {
            visible: root.s?.hay ?? false
            enabled: !admin.busy
            icon: "terminal"
            text: L10n.t("Permitir entrar en este equipo")
            subtext: root.s?.activo ? L10n.t("Encendido, también al reiniciar. El cortafuegos deja pasar su puerto y frena a quien prueba contraseñas.") : L10n.t("Apagado: nadie puede entrar por SSH")
            checked: root.s?.activo ?? false
            onToggled: admin.send({ que: "ssh_encender", valor: checked })
        }
        Card {
            visible: root.s?.activo ?? false
            icon: "lan"
            label: L10n.t("Para entrar desde otro equipo de tu red")
            subtext: root.command

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Copiar")
                onClicked: Quickshell.execDetached(["wl-copy", "--", root.command])
            }
        }
        InfoRow {
            visible: root.s?.activo ?? false
            icon: "fingerprint"
            label: L10n.t("Huella de este equipo")
            subtext: L10n.t("Tiene que ser la que enseñe el otro la primera vez")
            value: root.s?.huella ?? ""
        }
        InfoRow {
            visible: (root.s?.sesiones ?? []).length > 0
            icon: "group"
            label: L10n.t("Conectados ahora")
            value: (root.s?.sesiones ?? []).map(x => x.replace(/\s+/g, " ")).join("\n")
        }

        SectionHeader {
            text: L10n.t("Llaves")
        }

        Expander {
            icon: "key"
            label: L10n.t("Llaves que pueden entrar")
            subtext: root.entry.length ? L10n.n(root.entry.length, "%1 llave", "%1 llaves") : L10n.t("Ninguna. Con una llave se entra sin escribir la contraseña, y es más seguro.")
            open: root.entry.length > 0
            trailing: [
                TextButton {
                    type: TextButton.Tonal
                    disabled: act.running
                    text: L10n.t("Agregar")
                    onClicked: add.open = true
                }
            ]

            Repeater {
                model: root.entry

                Card {
                    id: key

                    required property var modelData

                    inner: true
                    label: modelData.nombre
                    subtext: `${modelData.tipo}  •  ${modelData.huella}`

                    IconButton {
                        type: IconButton.Text
                        icon: "delete"
                        onClicked: act.go("quitar", key.modelData.huella)
                    }
                }
            }
        }
        Card {
            icon: "vpn_key"
            label: L10n.t("Tu llave, para entrar en otros equipos")
            subtext: keys.value?.mia || L10n.t("Todavía no tienes")

            TextButton {
                type: TextButton.Tonal
                disabled: act.running
                text: keys.value?.mia ? L10n.t("Copiar") : L10n.t("Crear")
                onClicked: keys.value?.mia ? Quickshell.execDetached(["wl-copy", "--", keys.value.mia]) : act.go("mia")
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.s?.hay ?? false
            enabled: !admin.busy
            spacing: 4

            SectionHeader {
                text: L10n.t("Seguridad")
            }

            ToggleRow {
                icon: "password"
                text: L10n.t("Entrar con contraseña")
                subtext: root.s?.llaves ? L10n.t("Ya tienes llaves: apagarlo es lo más seguro") : L10n.t("Para apagarlo hace falta tener alguna llave")
                checked: root.s?.clave ?? true
                disabled: !root.s?.llaves && (root.s?.clave ?? true)
                onToggled: root.save({ clave: checked })
            }
            ToggleRow {
                icon: "person"
                text: L10n.t("Solo mi usuario")
                subtext: L10n.t("Los demás usuarios del equipo no podrán entrar por SSH")
                checked: (root.s?.solo ?? "") !== ""
                onToggled: root.save({ solo: checked })
            }
            ToggleRow {
                icon: "shield_person"
                text: L10n.t("Permitir entrar como root")
                subtext: L10n.t("Solo con llave. Casi nunca hace falta.")
                checked: root.s?.root ?? false
                onToggled: root.save({ root: checked })
            }
            TextFieldRow {
                id: port

                icon: "tag"
                label: L10n.t("Puerto")
                subtext: L10n.t("Cambiarlo quita ruido en el registro, pero no protege por sí solo")
                value: String(root.s?.puerto ?? 22)
                validate: /^\d{2,5}$/
                smallField: true
                onEditingFinished: v => {
                    if (field.valid && v && Number(v) !== root.s?.puerto)
                        root.save({ puerto: Number(v) });
                }
            }
        }
    }
}
