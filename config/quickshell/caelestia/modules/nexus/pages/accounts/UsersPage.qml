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

PageBase {
    id: root

    readonly property int admins: (data.value ?? []).filter(u => u.admin).length

    title: L10n.t("Otros usuarios")

    Datos {
        id: data

        cmd: "usuarios"
    }

    PasswordDialog {
        id: password

        onFinished: data.reload()
    }

    Process {
        id: act

        function go(...args): void {
            exec([Quickshell.shellPath("modules/nexus/cuentas.py"), ...args]);
        }

        stderr: StdioCollector {
            id: why
        }
        onExited: code => {
            password.ok = code === 0;
            password.result = code === 0 ? L10n.t("Cuenta actualizada") : code === 3 ? L10n.t("No se cambió nada: se canceló la contraseña.") : why.text.trim();
            data.reload();
        }
    }

    ContentDialog {
        id: remove

        property string user
        property bool files

        title: L10n.t("¿Quitar la cuenta de %1?").arg(user)
        message: L10n.t("No podrá volver a iniciar sesión en este equipo.")
        acceptLabel: L10n.t("Quitar")
        accentCancel: true
        onOpenChanged: files = false
        onAccepted: act.go("quitar", user, files ? "1" : "0")
        content: ToggleRow {
            text: L10n.t("Eliminar también sus archivos")
            subtext: L10n.t("Su carpeta personal se borra para siempre")
            checked: remove.files
            onToggled: remove.files = checked
        }
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: password.result !== ""
            severity: password.ok ? "success" : "warning"
            title: password.result
            action: L10n.t("Entendido")
            onClicked: password.result = ""
        }

        Card {
            icon: "person_add"
            label: L10n.t("Agregar otro usuario")
            subtext: L10n.t("Crea una cuenta local en este equipo")

            TextButton {
                text: L10n.t("Agregar cuenta")
                onClicked: password.add()
            }
        }

        Repeater {
            model: data.value ?? []

            Expander {
                id: account

                required property var modelData
                readonly property bool me: modelData.user === SysInfo.user

                icon: "person"
                label: me ? L10n.t("%1 (tú)").arg(modelData.user) : modelData.user
                subtext: modelData.admin ? L10n.t("Administrador") : L10n.t("Usuario estándar")

                Card {
                    inner: true
                    label: L10n.t("Contraseña")

                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Cambiar")
                        onClicked: password.ask(account.modelData.user)
                    }
                }
                Card {
                    inner: true
                    label: L10n.t("Tipo de cuenta")
                    subtext: account.modelData.admin && root.admins === 1 ? L10n.t("Es el único administrador, así que tiene que seguir siéndolo") : ""

                    ChoiceBox {
                        enabled: !act.running && !(account.modelData.admin && root.admins === 1)
                        options: [{ text: L10n.t("Administrador"), value: true }, { text: L10n.t("Usuario estándar"), value: false }]
                        current: account.modelData.admin
                        onChosen: v => act.go("tipo", account.modelData.user, v ? "1" : "0")
                    }
                }
                InfoRow {
                    inner: true
                    label: L10n.t("Intérprete de órdenes")
                    value: account.modelData.shell
                }
                Card {
                    inner: true
                    visible: !account.me
                    label: L10n.t("Quitar esta cuenta")

                    TextButton {
                        type: TextButton.Tonal
                        disabled: act.running
                        text: L10n.t("Quitar")
                        onClicked: {
                            remove.user = account.modelData.user;
                            remove.open = true;
                        }
                    }
                }
            }
        }
    }
}
