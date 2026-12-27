pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Caelestia.Config
import Caelestia.Models
import qs.components.filedialog
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property string query
    property string filter: "todas"
    property int limit: 60
    readonly property var shown: {
        const q = query.toLowerCase();
        const f = Fuentes.list.filter(f => f.n.toLowerCase().includes(q) && (filter === "todas" || (filter === "mias" ? f.mia : filter === "variables" ? f.var : f.mono)));
        // Las recién instaladas, delante
        return [...f.filter(x => Fuentes.fresh.includes(x.n)), ...f.filter(x => !Fuentes.fresh.includes(x.n))];
    }
    readonly property var good: Fuentes.results.filter(r => r.state === "ok")
    readonly property var same: Fuentes.results.filter(r => r.state === "ya")
    readonly property var bad: Fuentes.results.filter(r => r.state === "no")

    function names(list: var): string {
        return [...new Set(list.map(r => r.name))].join(", ");
    }

    title: L10n.t("Fuentes")

    PageColumn {
        page: root

        // --- Arrastrar y soltar
        SectionHeader {
            first: true
            text: L10n.t("Agregar fuentes")
        }
        Rectangle {
            id: zone

            Layout.fillWidth: true
            implicitHeight: 112
            radius: Fluent.radius
            color: drop.containsDrag ? Qt.alpha(Fluent.accent, 0.14) : Fluent.card

            Behavior on color {
                ColorAnimation {
                    duration: Fluent.normal
                }
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: drop.containsDrag ? Fluent.accent : Fluent.strongStroke
                    strokeWidth: drop.containsDrag ? 2 : 1
                    strokeStyle: ShapePath.DashLine
                    dashPattern: drop.containsDrag ? [4, 3] : [6, 5]
                    fillColor: "transparent"

                    PathRectangle {
                        x: 1
                        y: 1
                        width: zone.width - 2
                        height: zone.height - 2
                        radius: Fluent.radius
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 6

                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !Fuentes.busy
                    text: drop.containsDrag ? "download" : "font_download"
                    size: 26
                    color: drop.containsDrag ? Fluent.accent : Fluent.text2
                }
                LoadingIndicator {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Fuentes.busy
                    implicitSize: 26
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Fuentes.busy ? L10n.t("Instalando…") : drop.containsDrag ? L10n.t("Suelta para instalar") : L10n.t("Arrastra y suelta para instalar")
                }
                LinkText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !drop.containsDrag && !Fuentes.busy
                    text: L10n.t("Buscar e instalar fuentes")
                    onClicked: browse.open()
                }
            }

            DropArea {
                id: drop

                anchors.fill: parent
                keys: ["text/uri-list"]
                onDropped: event => {
                    Fuentes.add([...event.urls]);
                    event.accept(Qt.CopyAction);
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            text: L10n.t("Archivos .ttf, .otf y .ttc, o un .zip con varios. Se instalan solo para tu usuario.")
            color: Fluent.text2
            font: Fluent.font(12)
        }

        InfoBar {
            Layout.topMargin: 8
            visible: root.good.length > 0
            severity: "success"
            title: L10n.n(new Set(root.good.map(r => r.name)).size, "Se instaló %1 fuente", "Se instalaron %1 fuentes")
            message: root.names(root.good)
        }
        InfoBar {
            Layout.topMargin: 8
            visible: root.same.length > 0
            title: L10n.t("Ya estaban instaladas")
            message: root.names(root.same)
        }
        InfoBar {
            Layout.topMargin: 8
            visible: root.bad.length > 0
            severity: "error"
            title: L10n.t("Estos archivos no son fuentes válidas")
            message: root.names(root.bad)
        }

        // --- Lista
        SectionHeader {
            text: L10n.t("Fuentes disponibles")
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            SearchBar {
                Layout.preferredWidth: 280
                placeholderText: L10n.t("Escribe aquí para buscar")
                onTextChanged: {
                    root.query = text;
                    root.limit = 60;
                }
            }
            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                text: L10n.n(root.shown.length, "%1 fuente", "%1 fuentes")
                color: Fluent.text2
                font: Fluent.font(12)
            }
            StyledText {
                text: L10n.t("Filtrar por:")
                rightPadding: 8
            }
            ChoiceBox {
                options: [{ text: L10n.t("Todas"), value: "todas" }, { text: L10n.t("Instaladas por ti"), value: "mias" }, { text: L10n.t("Variables"), value: "variables" }, { text: L10n.t("De ancho fijo"), value: "mono" }]
                current: root.filter
                onChosen: v => root.filter = v
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(root.cappedWidth / 230))
            columnSpacing: 8
            rowSpacing: 8
            uniformCellWidths: true

            Repeater {
                model: ScriptModel {
                    objectProp: "n"
                    values: root.shown.slice(0, root.limit)
                }

                ConnectedRect {
                    id: tile

                    required property var modelData
                    readonly property bool fresh: Fuentes.fresh.includes(modelData.n)

                    Layout.fillWidth: true
                    implicitHeight: 124
                    color: tileMouse.pressed ? Fluent.cardPressed : tileMouse.containsMouse ? Fluent.cardHover : Fluent.card
                    border.color: fresh ? Fluent.accent : Fluent.cardStroke

                    Text {
                        x: 14
                        y: 12
                        width: parent.width - 28
                        height: 50
                        text: "AaBbCc 123"
                        color: Fluent.text
                        font.family: tile.modelData.n
                        font.pixelSize: 24
                        renderType: Text.NativeRendering
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                    StyledText {
                        x: 14
                        y: 74
                        width: parent.width - 28
                        text: tile.modelData.n
                        font: Fluent.font(13)
                        elide: Text.ElideRight
                    }
                    StyledText {
                        x: 14
                        y: 94
                        width: parent.width - 28
                        text: [L10n.n(Math.max(1, tile.modelData.e.length), "%1 estilo", "%1 estilos"), tile.modelData.var ? L10n.t("variable") : "", tile.fresh ? L10n.t("nueva") : ""].filter(x => x).join(", ")
                        color: tile.fresh ? Fluent.accent : Fluent.text2
                        font: Fluent.font(12)
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: tileMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            Fuentes.selected = tile.modelData.n;
                            root.nState.openSubPage("fuentes.detalle");
                        }
                    }
                }
            }
        }

        TextButton {
            Layout.topMargin: 8
            visible: root.shown.length > root.limit
            type: TextButton.Tonal
            text: L10n.t("Mostrar más (%1)").arg(root.shown.length - root.limit)
            onClicked: root.limit += 60
        }

        SectionHeader {
            text: L10n.t("Opciones relacionadas")
        }
        InfoRow {
            icon: "text_fields"
            label: L10n.t("Fuente del shell")
            subtext: L10n.t("La usan los paneles de Caelestia. Esta ventana y el menú Inicio siempre usan la de Windows.")
            value: GlobalConfig.appearance.font.body.family
        }
        RowButton {
            icon: "shopping_bag"
            text: L10n.t("Obtener más fuentes")
            subtext: "fonts.google.com"
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", "https://fonts.google.com"])
        }
    }

    FileDialog {
        id: browse

        title: L10n.t("Buscar e instalar fuentes")
        nameFilters: ["*.ttf", "*.otf", "*.ttc", "*.zip"]
        onAccepted: path => Fuentes.add([path])
    }
}
