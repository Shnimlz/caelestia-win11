import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Recuperación"

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            text: "Si tienes problemas con el equipo, estas opciones pueden ayudar."
            wrapMode: Text.WordWrap
        }

        Card {
            icon: "history"
            label: "Instantáneas del sistema"
            subtext: "Btrfs guarda el estado antes de cada actualización. Se pueden arrancar desde el menú de Limine."

            TextButton {
                type: TextButton.Tonal
                text: "Ver lista"
                onClicked: Terminal.run("sudo snapper list", "Instantáneas de Btrfs")
            }
            TextButton {
                type: TextButton.Tonal
                text: "Crear ahora"
                onClicked: Terminal.run("sudo snapper create -d 'Desde Configuración' && sudo snapper list | tail -n 5", "Crear una instantánea")
            }
        }

        Card {
            icon: "settings_backup_restore"
            label: "Revertir una actualización"
            subtext: "Reinstala la versión anterior de un paquete desde la caché de pacman"

            TextButton {
                type: TextButton.Tonal
                text: "Ver paquetes"
                onClicked: Terminal.run("ls -t /var/cache/pacman/pkg/*.pkg.tar.zst | head -n 40; echo; echo 'Para volver atrás: sudo pacman -U <archivo>'", "Versiones guardadas")
            }
        }

        Card {
            icon: "developer_board"
            label: "Inicio avanzado"
            subtext: "Reinicia y entra en la configuración del firmware (UEFI)"

            TextButton {
                type: TextButton.Tonal
                text: "Reiniciar ahora"
                onClicked: confirm.open = true
            }
        }
    }

    ContentDialog {
        id: confirm

        title: "¿Reiniciar en el firmware?"
        message: "El equipo se reiniciará ahora mismo. Guarda tu trabajo antes de seguir."
        acceptLabel: "Reiniciar ahora"
        accentCancel: true
        onAccepted: Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"])
    }
}
