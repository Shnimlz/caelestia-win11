pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus
import qs.modules.nexus.fluent

// Abre la ventana de Configuración. Como en Windows, solo hay una: si ya está abierta, pasa al frente
// y va a la página pedida.
Singleton {
    id: root

    property var current: null
    property string eventUnit // servicio con el que se abre el Visor de eventos

    // `page`: ruta de `PageRegistry` («system/sonido») o un identificador del Nexus original («audio»).
    // `from`: estado que continúa (al sacar a una ventana la versión incrustada).
    function create(parent: Item, props: var, page = "", from = null): void {
        if (current) {
            if (page)
                current.nState.open(page);
            root.focus();
            return;
        }
        const win = nexusComp.createObject(parent ?? dummy, props);
        if (!win)
            return;
        current = win;
        if (from)
            win.nState.jump(from.currentPageIdx, [...from.subPageIdxStack], false);
        else if (page)
            win.nState.open(page);
        win.nState.past = [];
    }

    function toplevel(): var {
        return Hypr.toplevels.values.find(w => w.title === current?.title && w.lastIpcObject?.class === "org.quickshell") ?? null;
    }

    function focus(): void {
        const t = toplevel();
        if (!t)
            return;
        if (Hooks.hasFunction("aero.activate"))
            Hooks.call("aero.activate", [t]);
        else
            t.wayland?.activate();
    }

    QtObject {
        id: dummy
    }

    Component {
        id: nexusComp

        FloatingWindow {
            id: win

            readonly property NexusState nState: nexus.nState
            // Hasta que el compositor la coloca, `screen` es la primera pantalla, que puede no ser esta
            readonly property ShellScreen shownScreen: (win.backingWindowVisible ? win.screen : null) ?? Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null

            color: Fluent.mica
            title: L10n.t("Configuración")

            onVisibleChanged: {
                if (!visible)
                    destroy();
            }
            Component.onDestruction: {
                if (root.current === win)
                    root.current = null;
            }

            implicitWidth: nexus.implicitWidth
            implicitHeight: nexus.implicitHeight
            minimumSize.width: 520
            minimumSize.height: 420

            contentItem.Config.screen: win.shownScreen?.name ?? ""
            contentItem.Tokens.screen: "Windows11"

            Nexus {
                id: nexus

                anchors.fill: parent
                win: win
                nState.screen: win.shownScreen
                nState.isWindow: true
                onClose: win.destroy()
            }
        }
    }
}
