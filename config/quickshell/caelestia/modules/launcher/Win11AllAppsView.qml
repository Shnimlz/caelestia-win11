pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components
import qs.components.controls
import qs.modules.launcher.services
import "items"

// «Todas las aplicaciones» por letra, con el índice que sale al pulsar una. También sirve para la
// lista larga de recomendados (`recent`).
Item {
    id: root

    required property ScreenState screenState
    property bool recent: false
    property bool index: false

    readonly property var letters: "#ABCDEFGHIJKLMNÑOPQRSTUVWXYZ".split("")

    readonly property var rows: {
        if (root.recent)
            return Win11Recent.files.map(f => ({ file: f }));
        const apps = [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay).map(a => ({
                    app: a,
                    letter: root.letterOf(a.name)
                }));
        apps.sort((a, b) => root.letters.indexOf(a.letter) - root.letters.indexOf(b.letter) || a.app.name.localeCompare(b.app.name));
        const out = [];
        let last = "";
        for (const a of apps) {
            if (a.letter !== last)
                out.push({ header: a.letter });
            last = a.letter;
            out.push(a);
        }
        return out;
    }

    signal goBack()
    signal contextMenuRequested(app: DesktopEntry, sourceItem: Item, localX: real, localY: real)

    function letterOf(name: string): string {
        const first = (name ?? "").trim()[0]?.toUpperCase() ?? "#";
        const c = first === "Ñ" ? first : first.normalize("NFD")[0];
        return root.letters.includes(c) ? c : "#";
    }

    function reset(): void {
        index = false;
        list.positionViewAtBeginning();
    }

    Text {
        x: 64
        y: 8
        height: 32
        verticalAlignment: Text.AlignVCenter
        text: root.recent ? L10n.t("Recomendado") : L10n.t("Todas las aplicaciones")
        color: Win11.text
        font: Win11.font(14, Font.DemiBold)
    }

    Win11Button {
        anchors.right: parent.right
        anchors.rightMargin: 64
        y: 12
        back: true
        text: L10n.t("Atrás")
        onClicked: root.goBack()
    }

    ListView {
        id: list

        anchors.fill: parent
        anchors.topMargin: 48
        anchors.leftMargin: 52
        anchors.rightMargin: 52
        anchors.bottomMargin: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows
        opacity: root.index ? 0 : 1
        scale: root.index ? 1.06 : 1
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 167
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutCubic
            }
        }

        delegate: Loader {
            id: row

            required property var modelData

            width: list.width
            height: modelData.file ? 56 : 40
            sourceComponent: modelData.header ? headerRow : modelData.file ? fileRow : appRow

            Component {
                id: headerRow

                Win11Surface {
                    onClicked: root.index = true

                    Text {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.header
                        color: Win11.text
                        font: Win11.font(14)
                    }
                }
            }

            Component {
                id: fileRow

                Win11RecentItem {
                    modelData: row.modelData
                    screenState: root.screenState
                }
            }

            Component {
                id: appRow

                Win11Surface {
                    id: app

                    onClicked: {
                        Apps.launch(row.modelData.app);
                        root.screenState.launcher = false;
                    }
                    onRightClicked: (x, y) => root.contextMenuRequested(row.modelData.app, app, x, y)

                    IconImage {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 24
                        source: Quickshell.iconPath(row.modelData.app.icon, "application-x-executable")
                    }

                    Text {
                        x: 52
                        width: parent.width - 64
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.app.name
                        color: Win11.text
                        font: Win11.font(12)
                        elide: Text.ElideRight
                    }
                }
            }
        }

        StyledScrollBar.vertical: StyledScrollBar {
            flickable: list
        }
    }

    // Índice de letras
    Grid {
        anchors.centerIn: list
        columns: 4
        spacing: 4
        opacity: root.index ? 1 : 0
        scale: root.index ? 1 : 0.85
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 167
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: root.letters

            Win11Surface {
                id: letter

                required property string modelData
                readonly property int at: root.rows.findIndex(r => r.header === modelData)

                width: 56
                height: 52
                enabled: at >= 0
                onClicked: {
                    list.positionViewAtIndex(at, ListView.Beginning);
                    root.index = false;
                }

                Text {
                    anchors.centerIn: parent
                    text: letter.modelData
                    color: letter.enabled ? Win11.text : Win11.text3
                    opacity: letter.enabled ? 1 : 0.5
                    font: Win11.font(16)
                }
            }
        }
    }
}
