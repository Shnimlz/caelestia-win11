pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Scheme
import qs.services
import qs.modules.launcher.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Temas")

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            text: L10n.t("Tema actual: %1").arg(Colours.scheme === "dynamic" ? L10n.t("del fondo de pantalla") : ["default", "main"].includes(Colours.flavour) ? Colours.scheme : `${Colours.scheme} ${Colours.flavour}`)
            color: Fluent.text2
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(root.cappedWidth / 200))
            columnSpacing: 16
            rowSpacing: 16
            uniformCellWidths: true

            Repeater {
                // El del fondo sale una vez; sus variantes se eligen en Colores
                model: [...ThemePicks.list.filter(s => s.name === "dynamic"), ...[...Schemes.list].filter(s => !s.name.startsWith("dynamic"))]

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
