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

    title: "Sistema"

    PageColumn {
        page: root

        DeviceHeader {
            nState: root.nState
        }

        NavRow {
            icon: "desktop_windows"
            text: "Pantalla"
            subtext: "Monitores, brillo, luz nocturna, resolución y escala"
            onClicked: root.nState.openSubPage("pantalla")
        }
        NavRow {
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
            text: "Sonido"
            subtext: "Niveles de volumen, salida, entrada y dispositivos de sonido"
            onClicked: root.nState.openSubPage("sonido")
        }
        NavRow {
            icon: "notifications"
            text: "Notificaciones"
            subtext: PersistentState.doNotDisturb ? "No molestar está activado" : "Alertas de aplicaciones y del sistema, no molestar"
            onClicked: root.nState.openSubPage("notificaciones")
        }
        NavRow {
            icon: "power_settings_new"
            text: "Energía"
            subtext: "Pantalla, suspensión, bloqueo y modo de energía"
            onClicked: root.nState.openSubPage("energia")
        }
        NavRow {
            icon: "hard_drive"
            text: "Almacenamiento"
            subtext: "Espacio en disco, unidades y recomendaciones de limpieza"
            onClicked: root.nState.openSubPage("almacenamiento")
        }
        NavRow {
            icon: "select_window"
            text: "Multitarea"
            subtext: "Flip 3D, Alt+Tab, mosaico y efectos de las ventanas"
            onClicked: root.nState.openSubPage("multitarea")
        }
        NavRow {
            icon: "verified"
            text: "Activación"
            subtext: "Estado de activación, licencia y clave del producto"
            onClicked: root.nState.openSubPage("activacion")
        }
        NavRow {
            icon: "build"
            text: "Solucionar problemas"
            subtext: "Servicios con fallos y errores de este arranque"
            onClicked: root.nState.openSubPage("problemas")
        }
        NavRow {
            icon: "restart_alt"
            text: "Recuperación"
            subtext: "Instantáneas de Btrfs e inicio en el firmware"
            onClicked: root.nState.openSubPage("recuperacion")
        }
        NavRow {
            icon: "content_paste"
            text: "Portapapeles"
            subtext: "Historial de lo que copias"
            onClicked: root.nState.openSubPage("portapapeles")
        }
        NavRow {
            icon: "tune"
            text: "Servicios del shell"
            subtext: "Letras de canciones, reproductor, gráfica y pasos de volumen"
            onClicked: root.nState.openSubPage("servicios")
        }
        NavRow {
            icon: "info"
            text: "Acerca de"
            subtext: "Especificaciones del dispositivo y de Linux"
            onClicked: root.nState.openSubPage("acerca")
        }
    }
}
