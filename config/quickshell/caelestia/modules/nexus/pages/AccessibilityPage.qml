import QtQuick
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Accesibilidad"

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: "Visión"
        }
        NavRow {
            icon: "format_size"
            text: "Tamaño del texto"
            subtext: "El de todo el shell y esta ventana"
            onClicked: root.nState.openSubPage("acc.texto")
        }
        NavRow {
            icon: "auto_awesome"
            text: "Efectos visuales"
            subtext: "Transparencia, animaciones y duración de las notificaciones"
            onClicked: root.nState.openSubPage("acc.efectos")
        }
        NavRow {
            icon: "arrow_selector_tool"
            text: "Puntero del mouse"
            subtext: "Tamaño y estilo"
            onClicked: root.nState.openSubPage("acc.puntero")
        }
        NavRow {
            icon: "filter_b_and_w"
            text: "Filtros de color"
            subtext: HyprSettings.get("screen.filter", "") ? "Activados" : "Escala de grises, invertidos y daltonismo"
            onClicked: root.nState.openSubPage("acc.filtros")
        }

        SectionHeader {
            text: "Audición e interacción"
        }
        NavRow {
            icon: "volume_up"
            text: "Sonido"
            subtext: "Volumen y dispositivos"
            onClicked: root.nState.open("system/sonido")
        }
        NavRow {
            icon: "keyboard"
            text: "Teclado"
            subtext: "Repetición de teclas y distribución"
            onClicked: root.nState.open("language/hora.teclado")
        }
        NavRow {
            icon: "mouse"
            text: "Mouse"
            subtext: "Velocidad, botones y rueda"
            onClicked: root.nState.open("devices/raton")
        }
    }
}
