pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.launcher.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Temas"
    Component.onCompleted: Schemes.reload() // puede haber cambiado fuera de aquí

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            text: `Tema actual: ${Schemes.currentScheme.replace(" default", "").replace("dynamic", "del fondo de pantalla")}`
            color: Fluent.text2
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(root.cappedWidth / 200))
            columnSpacing: 16
            rowSpacing: 16
            uniformCellWidths: true

            Repeater {
                model: Schemes.list

                ColumnLayout {
                    id: cell

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 8

                    ThemeTile {
                        id: tile

                        Layout.fillWidth: true
                        Layout.preferredHeight: width * 0.6
                        modelData: cell.modelData
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: tile.label
                        horizontalAlignment: Text.AlignHCenter
                        font: Fluent.font(12)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
