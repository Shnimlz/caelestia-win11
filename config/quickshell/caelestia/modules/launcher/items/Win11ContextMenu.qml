pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.modules.bar.components
import qs.modules.launcher.services
import qs.utils

// Clic derecho sobre una app en Inicio
Item {
    id: root

    required property ScreenState screenState

    property DesktopEntry targetApp: null
    readonly property alias isOpen: menu.open

    readonly property var favs: [...(GlobalConfig.launcher.favouriteApps ?? [])]
    readonly property int pinnedIndex: targetApp ? favs.findIndex(f => f === targetApp.id || Strings.testRegexList([f], targetApp.id)) : -1

    function openFor(app: DesktopEntry, sourceItem: Item, localX: real, localY: real): void {
        if (!app || !sourceItem)
            return;
        targetApp = app;
        const p = sourceItem.mapToItem(root, localX, localY);
        menu.x = Math.max(8, Math.min(root.width - menu.width - 8, p.x));
        menu.y = Math.max(8, Math.min(root.height - menu.height - 8, p.y));
        menu.open = true;
    }

    function close(): void {
        menu.open = false;
    }

    function movePin(to: int): void {
        const list = favs;
        list.splice(to, 0, list.splice(pinnedIndex, 1)[0]);
        GlobalConfig.launcher.favouriteApps = list;
    }

    anchors.fill: parent
    z: 100

    MouseArea {
        anchors.fill: parent
        enabled: menu.open
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
        onWheel: root.close()
    }

    Win11Menu {
        id: menu

        menuWidth: 248
        entries: {
            const app = root.targetApp;
            if (!app)
                return [];
            const i = root.pinnedIndex;
            const list = [{ icon: "open_in_new", text: "Abrir", run: () => {
                        Apps.launch(app);
                        root.screenState.launcher = false;
                    } }];
            const actions = [...(app.actions ?? [])].slice(0, 6);
            for (const action of actions)
                list.push({ icon: "arrow_outward", text: action.name, run: () => {
                        action.execute();
                        root.screenState.launcher = false;
                    } });
            list.push({ separator: true });
            if (i > 0) {
                list.push({ icon: "vertical_align_top", text: "Mover al principio", run: () => root.movePin(0) });
                list.push({ icon: "arrow_back", text: "Mover a la izquierda", run: () => root.movePin(i - 1) });
            }
            if (i >= 0 && i < root.favs.length - 1)
                list.push({ icon: "arrow_forward", text: "Mover a la derecha", run: () => root.movePin(i + 1) });
            list.push({ icon: i >= 0 ? "keep_off" : "keep", text: i >= 0 ? "Desanclar de Inicio" : "Anclar a Inicio", run: () => {
                    GlobalConfig.launcher.favouriteApps = i >= 0 ? root.favs.filter((_, k) => k !== i) : [...root.favs, app.id];
                } });
            void TaskbarPins.apps;
            list.push({ icon: "bottom_panel_open", text: TaskbarPins.isPinned(app.id) ? "Desanclar de la barra de tareas" : "Anclar a la barra de tareas", run: () => TaskbarPins.toggle(app.id) });
            return list;
        }
    }
}
