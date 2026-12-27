import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Recuperación")

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            text: L10n.t("Si tienes problemas con el equipo, estas opciones pueden ayudar.")
            wrapMode: Text.WordWrap
        }

        NavRow {
            icon: "settings_backup_restore"
            text: L10n.t("Puntos de restauración")
            subtext: L10n.t("Vuelve el sistema a como estaba antes de una instalación o de otra fecha")
            onClicked: root.nState.open("updates/act.avanzadas/act.puntos")
        }
        NavRow {
            icon: "undo"
            text: L10n.t("Revertir una actualización")
            subtext: L10n.t("Reinstala la versión anterior de un paquete desde la caché de pacman")
            onClicked: root.nState.open("updates/act.avanzadas/act.versiones")
        }

        Card {
            icon: "developer_board"
            label: L10n.t("Inicio avanzado")
            subtext: L10n.t("Reinicia y entra en la configuración del firmware (UEFI)")

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Reiniciar ahora")
                onClicked: confirm.open = true
            }
        }
    }

    ContentDialog {
        id: confirm

        title: L10n.t("¿Reiniciar en el firmware?")
        message: L10n.t("El equipo se reiniciará ahora mismo. Guarda tu trabajo antes de seguir.")
        acceptLabel: L10n.t("Reiniciar ahora")
        accentCancel: true
        onAccepted: Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"])
    }
}
