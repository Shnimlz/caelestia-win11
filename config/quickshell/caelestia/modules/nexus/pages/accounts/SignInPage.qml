import QtQuick
import Caelestia.Config
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Opciones de inicio de sesión"

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: "Maneras de iniciar sesión"
        }

        Card {
            icon: "password"
            label: "Contraseña"
            subtext: "Inicia sesión con la contraseña de tu cuenta"

            TextButton {
                type: TextButton.Tonal
                text: "Cambiar"
                onClicked: Terminal.run("passwd", "Cambiar la contraseña")
            }
        }
        ToggleRow {
            icon: "fingerprint"
            text: "Huella digital"
            subtext: "Hace falta un lector compatible con fprintd"
            checked: GlobalConfig.lock.enableFprint
            onToggled: GlobalConfig.lock.enableFprint = checked
        }
        ToggleRow {
            icon: "familiar_face_and_zone"
            text: "Reconocimiento facial"
            subtext: "Hace falta una cámara y Howdy o Visage"
            checked: GlobalConfig.lock.enableFaceAuth
            onToggled: GlobalConfig.lock.enableFaceAuth = checked
        }

        SectionHeader {
            text: "Configuración adicional"
        }

        ToggleRow {
            icon: "bedtime"
            text: "Pedir la contraseña al salir de la suspensión"
            checked: GlobalConfig.general.idle.lockBeforeSleep
            onToggled: GlobalConfig.general.idle.lockBeforeSleep = checked
        }
        NavRow {
            icon: "lock_clock"
            text: "Bloqueo por inactividad"
            subtext: "Cuánto espera el equipo antes de bloquearse"
            onClicked: root.nState.open("system/energia")
        }
    }
}
