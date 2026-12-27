pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Cámara")

    Datos {
        id: data

        cmd: "camara"
    }

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: L10n.t("Cámaras conectadas")
        }

        Repeater {
            model: data.value?.camaras ?? []

            InfoRow {
                required property var modelData

                icon: "photo_camera"
                label: modelData.name || L10n.t("Cámara")
                value: modelData.dev
            }
        }
        Card {
            visible: data.value !== null && data.value.camaras.length === 0
            icon: "no_photography"
            label: L10n.t("No hay ninguna cámara conectada")
        }

        SectionHeader {
            text: L10n.t("Las están usando ahora")
        }

        Repeater {
            model: data.value?.usan ?? []

            Card {
                required property string modelData

                icon: "videocam"
                label: modelData
            }
        }
        Card {
            visible: data.value !== null && data.value.usan.length === 0
            icon: "check_circle"
            label: L10n.t("Ninguna aplicación está usando la cámara")
        }
    }
}
