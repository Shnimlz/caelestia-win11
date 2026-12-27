import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Hora e idioma"

    PageColumn {
        page: root

        StyledText {
            Layout.bottomMargin: -4
            text: Qt.formatDateTime(Time.date, "HH:mm")
            font: Fluent.font(48, Font.DemiBold)
        }
        StyledText {
            Layout.bottomMargin: 20
            text: Time.date.toLocaleDateString(Qt.locale("es_ES"), "dddd, d 'de' MMMM 'de' yyyy")
            color: Fluent.text2
        }

        NavRow {
            icon: "calendar_month"
            text: "Fecha y hora"
            subtext: "Zona horaria y ajuste automático"
            onClicked: root.nState.openSubPage("hora.fecha")
        }
        NavRow {
            icon: "translate"
            text: "Idioma y región"
            subtext: "Unidades, clima y formato de hora"
            onClicked: root.nState.openSubPage("hora.region")
        }
        NavRow {
            icon: "keyboard"
            text: "Escritura"
            subtext: "Distribución del teclado y repetición de teclas"
            onClicked: root.nState.openSubPage("hora.teclado")
        }
    }
}
