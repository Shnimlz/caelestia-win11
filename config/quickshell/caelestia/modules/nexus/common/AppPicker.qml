pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// «Selecciona una aplicación predeterminada»
ContentDialog {
    id: root

    property var chosen: null
    property var filter: () => true
    property var suggested: [] // identificadores que van arriba, como «Aplicaciones sugeridas»
    property string current // la que se usa ahora

    signal picked(app: DesktopEntry)

    title: L10n.t("Selecciona una aplicación")
    acceptLabel: L10n.t("Establecer como predeterminada")
    acceptAllowed: chosen !== null
    dialogWidth: 480
    contentHeight: 380
    onOpenChanged: chosen = null
    onAccepted: picked(chosen)

    content: ColumnLayout {
        spacing: 8

        SearchBar {
            id: search

            Layout.fillWidth: true
            placeholderText: L10n.t("Buscar aplicaciones")
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: [...DesktopEntries.applications.values].filter(a => !a.noDisplay && root.filter(a) && a.name.toLowerCase().includes(search.text.toLowerCase())).sort((a, b) => root.suggested.includes(b.id) - root.suggested.includes(a.id) || a.name.localeCompare(b.name))

            delegate: Item {
                id: item

                required property DesktopEntry modelData

                width: ListView.view?.width ?? 0
                height: 48

                StateLayer {
                    anchors.margins: 1
                    manualHoverOverride: root.chosen === item.modelData
                    onClicked: root.chosen = item.modelData
                }
                Rectangle {
                    x: 1
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: root.chosen === item.modelData ? 16 : 0
                    radius: 1.5
                    color: Fluent.accent
                }
                IconImage {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 28
                    asynchronous: true
                    source: Quickshell.iconPath(item.modelData.icon, "application-x-executable")
                }
                StyledText {
                    x: 56
                    width: parent.width - 66 - note.width
                    anchors.verticalCenter: parent.verticalCenter
                    text: item.modelData.name
                    elide: Text.ElideRight
                }
                StyledText {
                    id: note

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.current === `${item.modelData.id}.desktop` ? L10n.t("Predeterminada") : root.suggested.includes(item.modelData.id) ? L10n.t("Sugerida") : ""
                    color: Fluent.text2
                    font: Fluent.font(12)
                }
            }
        }
    }
}
