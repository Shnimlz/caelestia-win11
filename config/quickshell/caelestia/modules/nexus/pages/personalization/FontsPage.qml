pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property string query
    readonly property var shown: (data.value ?? []).filter(f => f.toLowerCase().includes(query.toLowerCase()))

    function use(family: string): void {
        const f = GlobalConfig.appearance.font;
        for (const role of ["body", "label", "title", "headline"])
            f[role].family = family;
    }

    title: "Fuentes"

    Datos {
        id: data

        cmd: "fuentes"
    }

    PageColumn {
        page: root

        InfoRow {
            icon: "text_fields"
            label: "Fuente del shell"
            subtext: "La usan los paneles de Caelestia. Esta ventana y el menú Inicio siempre usan la de Windows."
            value: GlobalConfig.appearance.font.body.family
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 24
            Layout.bottomMargin: 8

            StyledText {
                Layout.fillWidth: true
                text: `Fuentes instaladas (${root.shown.length})`
                font: Fluent.font(14, Font.DemiBold)
            }
            SearchBar {
                Layout.preferredWidth: 260
                placeholderText: "Buscar fuentes"
                onTextChanged: root.query = text
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(root.cappedWidth / 230))
            columnSpacing: 8
            rowSpacing: 8
            uniformCellWidths: true

            Repeater {
                model: root.shown.slice(0, 60)

                ConnectedRect {
                    id: tile

                    required property string modelData

                    Layout.fillWidth: true
                    implicitHeight: 116
                    color: tileMouse.containsMouse ? Fluent.cardHover : Fluent.card

                    Text {
                        x: 14
                        y: 14
                        width: parent.width - 28
                        height: 50
                        text: "AaBbCc 123"
                        color: Fluent.text
                        font.family: tile.modelData
                        font.pixelSize: 24
                        renderType: Text.NativeRendering
                        elide: Text.ElideRight
                    }
                    StyledText {
                        x: 14
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12
                        width: parent.width - 28
                        text: tile.modelData
                        font: Fluent.font(12)
                        color: Fluent.text2
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: tileMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            ask.family = tile.modelData;
                            ask.open = true;
                        }
                    }
                }
            }
        }

        StyledText {
            visible: root.shown.length > 60
            text: `Se muestran 60 de ${root.shown.length}. Busca para ver el resto.`
            color: Fluent.text2
        }
    }

    ContentDialog {
        id: ask

        property string family

        title: family
        message: "¿Usar esta fuente en los paneles del shell?"
        acceptLabel: "Usar esta fuente"
        onAccepted: root.use(family)
        content: Text {
            text: "El veloz murciélago hindú comía feliz cardillo y kiwi. 0123456789"
            color: Fluent.text
            font.family: ask.family
            font.pixelSize: 20
            wrapMode: Text.WordWrap
        }
    }
}
