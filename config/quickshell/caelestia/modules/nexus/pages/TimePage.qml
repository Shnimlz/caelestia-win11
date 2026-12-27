import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Hora e idioma")

    PageColumn {
        page: root

        StyledText {
            Layout.bottomMargin: -4
            text: Qt.formatDateTime(Time.date, "HH:mm")
            font: Fluent.font(48, Font.DemiBold)
        }
        StyledText {
            Layout.bottomMargin: 20
            text: Time.date.toLocaleDateString(L10n.locale, L10n.t("dddd, d 'de' MMMM 'de' yyyy"))
            color: Fluent.text2
        }

        NavRow {
            icon: "calendar_month"
            text: L10n.t("Fecha y hora")
            subtext: L10n.t("Zona horaria y ajuste automático")
            onClicked: root.nState.openSubPage("hora.fecha")
        }
        NavRow {
            icon: "translate"
            text: L10n.t("Idioma y región")
            subtext: L10n.t("Unidades, clima y formato de hora")
            onClicked: root.nState.openSubPage("hora.region")
        }
        NavRow {
            icon: "keyboard"
            text: L10n.t("Escritura")
            subtext: L10n.t("Distribución del teclado y repetición de teclas")
            onClicked: root.nState.openSubPage("hora.teclado")
        }
    }
}
