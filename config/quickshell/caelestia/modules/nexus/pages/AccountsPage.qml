import QtQuick
import QtQuick.Layouts
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Cuentas"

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
                    text: "Cuenta local"
                }
                StyledText {
                    text: SysInfo.hostname
                    color: Fluent.text2
                }
            }
        }

        NavRow {
            icon: "badge"
            text: "Tu información"
            subtext: "Foto de perfil"
            onClicked: root.nState.openSubPage("cuenta.info")
        }
        NavRow {
            icon: "key"
            text: "Opciones de inicio de sesión"
            subtext: "Contraseña, huella, bloqueo"
            onClicked: root.nState.openSubPage("cuenta.acceso")
        }
        NavRow {
            icon: "group"
            text: "Otros usuarios"
            subtext: "Cuentas de este equipo"
            onClicked: root.nState.openSubPage("cuenta.usuarios")
        }
    }
}
