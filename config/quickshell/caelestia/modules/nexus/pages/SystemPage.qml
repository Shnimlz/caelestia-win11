import QtQuick
import Quickshell.Services.UPower
import Caelestia.State
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Sistema")

    PageColumn {
        page: root

        DeviceHeader {
            nState: root.nState
        }

        NavRow {
            icon: "desktop_windows"
            text: L10n.t("Pantalla")
            subtext: L10n.t("Monitores, brillo, luz nocturna, resolución y escala")
            onClicked: root.nState.openSubPage("pantalla")
        }
        NavRow {
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
            text: L10n.t("Sonido")
            subtext: L10n.t("Niveles de volumen, salida, entrada y dispositivos de sonido")
            onClicked: root.nState.openSubPage("sonido")
        }
        NavRow {
            icon: "notifications"
            text: L10n.t("Notificaciones")
            subtext: PersistentState.doNotDisturb ? L10n.t("No molestar está activado") : L10n.t("Alertas de aplicaciones y del sistema, no molestar")
            onClicked: root.nState.openSubPage("notificaciones")
        }
        NavRow {
            icon: "power_settings_new"
            text: L10n.t("Energía")
            subtext: L10n.t("Pantalla, suspensión, bloqueo y modo de energía")
            onClicked: root.nState.openSubPage("energia")
        }
        NavRow {
            icon: "hard_drive"
            text: L10n.t("Almacenamiento")
            subtext: L10n.t("Espacio en disco, unidades y recomendaciones de limpieza")
            onClicked: root.nState.openSubPage("almacenamiento")
        }
        NavRow {
            icon: "select_window"
            text: L10n.t("Multitarea")
            subtext: L10n.t("Flip 3D, Alt+Tab, mosaico y efectos de las ventanas")
            onClicked: root.nState.openSubPage("multitarea")
        }
        NavRow {
            icon: "verified"
            text: L10n.t("Activación")
            subtext: L10n.t("Estado de activación, licencia y clave del producto")
            onClicked: root.nState.openSubPage("activacion")
        }
        NavRow {
            icon: "build"
            text: L10n.t("Solucionar problemas")
            subtext: L10n.t("Servicios con fallos y errores de este arranque")
            onClicked: root.nState.openSubPage("problemas")
        }
        NavRow {
            icon: "restart_alt"
            text: L10n.t("Recuperación")
            subtext: L10n.t("Instantáneas de Btrfs e inicio en el firmware")
            onClicked: root.nState.openSubPage("recuperacion")
        }
        NavRow {
            icon: "content_paste"
            text: L10n.t("Portapapeles")
            subtext: L10n.t("Historial de lo que copias")
            onClicked: root.nState.openSubPage("portapapeles")
        }
        NavRow {
            icon: "tune"
            text: L10n.t("Servicios del shell")
            subtext: L10n.t("Letras de canciones, reproductor, gráfica y pasos de volumen")
            onClicked: root.nState.openSubPage("servicios")
        }
        NavRow {
            icon: "info"
            text: L10n.t("Acerca de")
            subtext: L10n.t("Especificaciones del dispositivo y de Linux")
            onClicked: root.nState.openSubPage("acerca")
        }
    }
}
