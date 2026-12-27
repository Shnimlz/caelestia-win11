import QtQuick
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Accesibilidad")

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: L10n.t("Visión")
        }
        NavRow {
            icon: "format_size"
            text: L10n.t("Tamaño del texto")
            subtext: L10n.t("El de todo el shell y esta ventana")
            onClicked: root.nState.openSubPage("acc.texto")
        }
        NavRow {
            icon: "auto_awesome"
            text: L10n.t("Efectos visuales")
            subtext: L10n.t("Transparencia, animaciones y duración de las notificaciones")
            onClicked: root.nState.openSubPage("acc.efectos")
        }
        NavRow {
            icon: "arrow_selector_tool"
            text: L10n.t("Puntero del mouse")
            subtext: L10n.t("Tamaño y estilo")
            onClicked: root.nState.openSubPage("acc.puntero")
        }
        NavRow {
            icon: "filter_b_and_w"
            text: L10n.t("Filtros de color")
            subtext: HyprSettings.get("screen.filter", "") ? L10n.t("Activados") : L10n.t("Escala de grises, invertidos y daltonismo")
            onClicked: root.nState.openSubPage("acc.filtros")
        }

        SectionHeader {
            text: L10n.t("Audición e interacción")
        }
        NavRow {
            icon: "volume_up"
            text: L10n.t("Sonido")
            subtext: L10n.t("Volumen y dispositivos")
            onClicked: root.nState.open("system/sonido")
        }
        NavRow {
            icon: "keyboard"
            text: L10n.t("Teclado")
            subtext: L10n.t("Repetición de teclas y distribución")
            onClicked: root.nState.open("language/hora.teclado")
        }
        NavRow {
            icon: "mouse"
            text: L10n.t("Mouse")
            subtext: L10n.t("Velocidad, botones y rueda")
            onClicked: root.nState.open("devices/raton")
        }
    }
}
