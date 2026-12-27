import QtQuick
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: L10n.t("Privacidad y seguridad")

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: L10n.t("Seguridad")
        }
        NavRow {
            icon: "shield"
            text: L10n.t("Seguridad de Linux")
            subtext: L10n.t("Cortafuegos, arranque seguro, cifrado y acceso remoto")
            onClicked: root.nState.openSubPage("seg.linux")
        }

        SectionHeader {
            text: L10n.t("Permisos de la aplicación")
        }
        NavRow {
            icon: "mic"
            text: L10n.t("Micrófono")
            subtext: L10n.t("Qué aplicaciones te están escuchando ahora")
            onClicked: root.nState.openSubPage("seg.micro")
        }
        NavRow {
            icon: "photo_camera"
            text: L10n.t("Cámara")
            subtext: L10n.t("Cámaras conectadas y quién las usa")
            onClicked: root.nState.openSubPage("seg.camara")
        }

        SectionHeader {
            text: L10n.t("Datos guardados")
        }
        NavRow {
            icon: "content_paste"
            text: L10n.t("Historial del portapapeles")
            subtext: L10n.t("Verlo o borrarlo")
            onClicked: root.nState.open("system/portapapeles")
        }
    }
}
