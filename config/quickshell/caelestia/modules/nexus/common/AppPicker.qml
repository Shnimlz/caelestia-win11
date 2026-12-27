pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// «Selecciona una aplicación predeterminada»
ContentDialog {
    id: root

    property var chosen: null
    property var filter: () => true

    signal picked(app: DesktopEntry)

    title: "Selecciona una aplicación"
    acceptLabel: "Establecer como predeterminada"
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
            placeholderText: "Buscar aplicaciones"
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: [...DesktopEntries.applications.values].filter(a => !a.noDisplay && root.filter(a) && a.name.toLowerCase().includes(search.text.toLowerCase())).sort((a, b) => a.name.localeCompare(b.name))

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
                    width: parent.width - 66
                    anchors.verticalCenter: parent.verticalCenter
                    text: item.modelData.name
                    elide: Text.ElideRight
                }
            }
        }
    }
}
