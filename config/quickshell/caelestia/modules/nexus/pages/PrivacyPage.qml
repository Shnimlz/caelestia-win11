import QtQuick
import qs.modules.nexus.common

PageBase {
    id: root

    title: "Privacidad y seguridad"

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: "Seguridad"
        }
        NavRow {
            icon: "shield"
            text: "Seguridad de Linux"
            subtext: "Cortafuegos, arranque seguro, cifrado y acceso remoto"
            onClicked: root.nState.openSubPage("seg.linux")
        }

        SectionHeader {
            text: "Permisos de la aplicación"
        }
        NavRow {
            icon: "mic"
            text: "Micrófono"
            subtext: "Qué aplicaciones te están escuchando ahora"
            onClicked: root.nState.openSubPage("seg.micro")
        }
        NavRow {
            icon: "photo_camera"
            text: "Cámara"
            subtext: "Cámaras conectadas y quién las usa"
            onClicked: root.nState.openSubPage("seg.camara")
        }

        SectionHeader {
            text: "Datos guardados"
        }
        NavRow {
            icon: "content_paste"
            text: "Historial del portapapeles"
            subtext: "Verlo o borrarlo"
            onClicked: root.nState.open("system/portapapeles")
        }
    }
}
