import QtQuick
import QtQuick.Layouts
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Un guiño: en Windows esta página pide la clave del producto
PageBase {
    id: root

    title: "Activación"

    PageColumn {
        page: root

        ConnectedRect {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            implicitHeight: 92

            Row {
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 16

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    radius: 20
                    color: Fluent.success

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "check"
                        size: 24
                        color: Fluent.light ? "#ffffff" : "#000000"
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        text: SysInfo.osPrettyName || "Linux"
                        font: Fluent.font(20, Font.DemiBold)
                    }
                    StyledText {
                        text: "Activado para siempre, en todos los equipos que quieras"
                        color: Fluent.text2
                    }
                }
            }
        }

        Expander {
            icon: "verified"
            label: "Estado de activación"
            subtext: "Activo"
            open: true

            InfoRow {
                inner: true
                label: "Licencia"
                value: "GPL y otras licencias libres"
            }
            InfoRow {
                inner: true
                label: "Clave del producto"
                value: "No hace falta"
            }
            InfoRow {
                inner: true
                label: "Caduca"
                value: "Nunca"
            }
            InfoRow {
                inner: true
                label: "Kernel"
                value: `Linux ${SysInfo.kernel}`
            }
        }

        Card {
            icon: "key"
            label: "Cambiar la clave de producto"
            subtext: "Aquí no hay nada que comprar"

            TextButton {
                type: TextButton.Tonal
                disabled: true
                text: "Cambiar"
            }
        }
    }
}
