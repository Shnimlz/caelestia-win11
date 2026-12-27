pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.components
import qs.modules.launcher.services
import qs.utils
import "items"

// Página principal de Inicio: 6 × 3 anclados por página y seis recomendados
Item {
    id: root

    required property ScreenState screenState
    property int page: 0
    // Con el buscador vacío, las flechas recorren los anclados. -1: nada marcado
    property int marked: -1

    readonly property int perPage: 18
    readonly property int pages: Math.max(1, Math.ceil(pinnedApps.length / perPage))

    readonly property var allApps: [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay)

    // Los favoritos del lanzador, en su orden
    readonly property var pinnedApps: {
        const result = [];
        for (const pattern of GlobalConfig.launcher.favouriteApps ?? []) {
            const app = root.allApps.find(a => !result.includes(a) && (a.id === pattern || Strings.testRegexList([pattern], a.id)));
            if (app)
                result.push(app);
        }
        return result;
    }

    readonly property var recommended: {
        const files = Win11Recent.files.slice(0, 6).map(f => ({ file: f }));
        if (files.length === 6)
            return files;
        const junk = ["url-handler", "urlhandler", "volman-settings", "uuctl", "uninstall", "openjdk", "bssh", "bvnc", "avahi"];
        const apps = Apps.search("").filter(a => a && !a.noDisplay && !root.pinnedApps.includes(a) && !junk.some(j => a.id.toLowerCase().includes(j)));
        return [...files, ...apps.slice(0, 6 - files.length).map(a => ({ app: a }))];
    }

    signal openAllApps()
    signal openRecent()
    signal contextMenuRequested(app: DesktopEntry, sourceItem: Item, localX: real, localY: real)

    function reset(): void {
        page = 0;
        marked = -1;
    }

    function move(dx: int, dy: int): void {
        const last = pinnedApps.length - 1;
        marked = marked < 0 ? 0 : Math.max(0, Math.min(last, marked + dx + dy * 6));
        page = Math.floor(marked / perPage);
    }

    function launchMarked(): void {
        const app = pinnedApps[Math.max(0, marked)];
        if (!app)
            return;
        Apps.launch(app);
        root.screenState.launcher = false;
    }

    Text {
        x: 64
        y: 8
        height: 32
        verticalAlignment: Text.AlignVCenter
        text: L10n.t("Anclado")
        color: Win11.text
        font: Win11.font(14, Font.DemiBold)
    }

    Win11Button {
        anchors.right: parent.right
        anchors.rightMargin: 64
        y: 12
        text: L10n.t("Todas las aplicaciones")
        onClicked: root.openAllApps()
    }

    Item {
        id: pinned

        x: 32
        y: 48
        width: 576
        height: 252
        clip: true

        Grid {
            id: grid

            columns: 6
            y: -root.page * pinned.height

            Behavior on y {
                NumberAnimation {
                    duration: 330
                    easing.type: Easing.OutExpo
                }
            }

            Repeater {
                model: root.pinnedApps

                Win11PinnedTile {
                    required property int index

                    screenState: root.screenState
                    selected: index === root.marked
                    onContextMenuRequested: (app, src, x, y) => root.contextMenuRequested(app, src, x, y)
                }
            }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (turn.running)
                    return;
                turn.start();
                root.page = Math.max(0, Math.min(root.pages - 1, root.page - Math.sign(event.angleDelta.y)));
            }
        }

        Timer {
            id: turn

            interval: 220
        }
    }

    // Puntos de página
    Column {
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: pinned.y + (pinned.height - height) / 2
        visible: root.pages > 1

        Repeater {
            model: root.pages

            Item {
                id: dot

                required property int index

                width: 14
                height: 14

                Rectangle {
                    anchors.centerIn: parent
                    width: dot.index === root.page ? 6 : 4
                    height: width
                    radius: width / 2
                    color: dot.index === root.page ? Win11.text2 : Win11.text3
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.page = dot.index
                }
            }
        }
    }

    Text {
        x: 64
        y: 324
        height: 32
        verticalAlignment: Text.AlignVCenter
        text: L10n.t("Recomendado")
        color: Win11.text
        font: Win11.font(14, Font.DemiBold)
    }

    Win11Button {
        anchors.right: parent.right
        anchors.rightMargin: 64
        y: 328
        visible: Win11Recent.files.length > 6
        text: L10n.t("Más")
        onClicked: root.openRecent()
    }

    Grid {
        x: 52
        y: 364
        columns: 2
        columnSpacing: 8

        Repeater {
            model: root.recommended

            Win11RecentItem {
                screenState: root.screenState
                onContextMenuRequested: (app, src, x, y) => root.contextMenuRequested(app, src, x, y)
            }
        }
    }
}
