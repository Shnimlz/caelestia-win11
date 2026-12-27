pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services
import qs.utils
import qs.modules.nexus.fluent

// Abre el Administrador de tareas (Ctrl+Mayús+Esc). Solo hay una ventana, como en Windows.
Singleton {
    id: root

    property var current: null
    property var prefs: ({})

    function show(page = ""): void {
        if (current) {
            if (page)
                current.content.go(page);
            return focus();
        }
        current = comp.createObject(holder);
        if (page)
            current.content.go(page);
    }

    // El atajo la cierra si ya estaba delante
    function toggle(): void {
        if (current && Hypr.activeToplevel === toplevel())
            current.destroy();
        else
            show();
    }

    function toplevel(): var {
        return Hypr.toplevels.values.find(w => w.title === current?.title && w.lastIpcObject?.class === "org.quickshell") ?? null;
    }

    function focus(): void {
        const t = toplevel();
        if (Hooks.hasFunction("aero.activate"))
            Hooks.call("aero.activate", [t]);
        else
            t?.wayland?.activate();
    }

    function setPref(key: string, value: var): void {
        const p = Object.assign({}, prefs);
        if (value === undefined)
            delete p[key];
        else
            p[key] = value;
        prefs = p;
        save.restart();
        if (key === "onTop")
            pin(!!value);
    }

    function pin(on: bool): void {
        const a = toplevel()?.address;
        if (a)
            Hypr.extras.batchMessage([`eval hl.dispatch(hl.dsp.window.pin({ action = "${on ? "set" : "unset"}", window = "address:0x${String(a).replace(/^0x/, "")}" }))`]);
    }

    Binding {
        target: Medidor
        property: "speed"
        value: root.prefs.speed ?? "normal"
    }

    FileView {
        id: file

        path: `${Paths.state}/task-manager.json`
        blockLoading: true
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                root.prefs = JSON.parse(text()) ?? {};
            } catch (e) {
                root.prefs = {};
            }
        }
    }

    Timer {
        id: save

        interval: 400
        onTriggered: file.setText(JSON.stringify(root.prefs))
    }

    QtObject {
        id: holder
    }

    Component {
        id: comp

        FloatingWindow {
            id: win

            readonly property alias content: content

            title: L10n.t("Administrador de tareas")
            color: Fluent.mica
            implicitWidth: content.implicitWidth
            implicitHeight: content.implicitHeight
            minimumSize.width: 620
            minimumSize.height: 420
            onVisibleChanged: {
                if (!visible)
                    destroy();
            }
            Component.onDestruction: {
                if (root.current === win)
                    root.current = null;
            }

            TaskWindow {
                id: content

                anchors.fill: parent
                win: win
                onClose: win.destroy()
            }

            Timer {
                interval: 500
                running: !!root.prefs.onTop
                onTriggered: root.pin(true)
            }
        }
    }
}
