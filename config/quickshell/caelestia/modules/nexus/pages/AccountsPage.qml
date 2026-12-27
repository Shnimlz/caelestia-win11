import QtQuick
import QtQuick.Layouts
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Cuentas")

    PageColumn {
        page: root

        Row {
            Layout.bottomMargin: 20
            spacing: 20

            Avatar {
                size: 92
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    text: SysInfo.user
                    font: Fluent.font(20, Font.DemiBold)
                }
                StyledText {
                    text: L10n.t("Cuenta local")
                }
                StyledText {
                    text: SysInfo.hostname
                    color: Fluent.text2
                }
            }
        }

        NavRow {
            icon: "badge"
            text: L10n.t("Tu información")
            subtext: L10n.t("Foto de perfil")
            onClicked: root.nState.openSubPage("cuenta.info")
        }
        NavRow {
            icon: "key"
            text: L10n.t("Opciones de inicio de sesión")
            subtext: L10n.t("Contraseña, huella, bloqueo")
            onClicked: root.nState.openSubPage("cuenta.acceso")
        }
        NavRow {
            icon: "group"
            text: L10n.t("Otros usuarios")
            subtext: L10n.t("Cuentas de este equipo")
            onClicked: root.nState.openSubPage("cuenta.usuarios")
        }
    }
}
