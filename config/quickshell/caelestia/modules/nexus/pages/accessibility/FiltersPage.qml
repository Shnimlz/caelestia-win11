pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property string filter: HyprSettings.get("screen.filter", "")
    property string last: filter || "gris"

    title: "Filtros de color"

    PageColumn {
        page: root

        // Muestra para comparar
        ConnectedRect {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            implicitHeight: 96

            Row {
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: ["#e81123", "#f7630c", "#ffb900", "#10893e", "#00b7c3", "#0078d7", "#744da9", "#e3008c"]

                    Rectangle {
                        required property string modelData

                        width: 56
                        height: 56
                        radius: 4
                        color: modelData
                    }
                }
            }
        }

        ToggleRow {
            icon: "filter_b_and_w"
            text: "Filtros de color"
            subtext: "Facilita distinguir los elementos de la pantalla"
            checked: root.filter !== ""
            onToggled: HyprSettings.set("screen.filter", checked ? root.last : "")
        }

        Expander {
            icon: "palette"
            label: "Filtro"
            open: true

            Repeater {
                model: [["gris", "Escala de grises"], ["invertir", "Colores invertidos"], ["deuteranopia", "Rojo y verde (verde débil, deuteranopía)"], ["protanopia", "Rojo y verde (rojo débil, protanopía)"], ["tritanopia", "Azul y amarillo (tritanopía)"]]

                RadioRow {
                    required property var modelData

                    text: modelData[1]
                    checked: root.last === modelData[0]
                    enabled: root.filter !== ""
                    opacity: enabled ? 1 : 0.5
                    onClicked: {
                        root.last = modelData[0];
                        HyprSettings.set("screen.filter", root.last);
                    }
                }
            }
        }

        InfoBar {
            message: "Se aplica a toda la pantalla con un sombreador de Hyprland, el mismo que usa la luz nocturna."
        }
    }
}
