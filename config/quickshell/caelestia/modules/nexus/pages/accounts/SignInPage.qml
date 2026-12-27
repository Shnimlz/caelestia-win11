import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Opciones de inicio de sesión")

    PasswordDialog {
        id: password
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

        SectionHeader {
            first: true
            text: L10n.t("Maneras de iniciar sesión")
        }

        Card {
            icon: "password"
            label: L10n.t("Contraseña")
            subtext: L10n.t("Inicia sesión con la contraseña de tu cuenta")

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Cambiar")
                onClicked: password.ask(SysInfo.user)
            }
        }
        ToggleRow {
            icon: "fingerprint"
            text: L10n.t("Huella digital")
            subtext: L10n.t("Hace falta un lector compatible con fprintd")
            checked: GlobalConfig.lock.enableFprint
            onToggled: GlobalConfig.lock.enableFprint = checked
        }
        ToggleRow {
            icon: "familiar_face_and_zone"
            text: L10n.t("Reconocimiento facial")
            subtext: L10n.t("Hace falta una cámara y Howdy o Visage")
            checked: GlobalConfig.lock.enableFaceAuth
            onToggled: GlobalConfig.lock.enableFaceAuth = checked
        }

        SectionHeader {
            text: L10n.t("Configuración adicional")
        }

        ToggleRow {
            icon: "bedtime"
            text: L10n.t("Pedir la contraseña al salir de la suspensión")
            checked: GlobalConfig.general.idle.lockBeforeSleep
            onToggled: GlobalConfig.general.idle.lockBeforeSleep = checked
        }
        NavRow {
            icon: "lock_clock"
            text: L10n.t("Bloqueo por inactividad")
            subtext: L10n.t("Cuánto espera el equipo antes de bloquearse")
            onClicked: root.nState.open("system/energia")
        }
    }
}
