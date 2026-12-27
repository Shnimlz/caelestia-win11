pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.taskmgr

// Clic derecho en un hueco de la barra, o en el botón de red y volumen
Singleton {
    id: root

    property ShellScreen screen: null
    property bool open
    property bool alive
    property real at
    property var entries: []

    function show(screen: ShellScreen, x: real): void {
        popup(screen, x, [
            { text: L10n.t("Administrador de tareas"), icon: "monitoring", run: () => TaskManager.show() },
            { text: L10n.t("Mostrar el escritorio"), icon: "desktop_windows", enabled: Hooks.hasFunction("aero.desktop"), run: () => Hooks.call("aero.desktop") },
            { separator: true },
            { text: L10n.t("Configuración de la barra de tareas"), icon: "settings", run: () => WindowFactory.create(null, {}, "wallpaper/panel.barra") }
        ]);
    }

    function quick(item: Item): void {
        popup(item.QsWindow.window.screen, item.mapToItem(null, 0, 0).x, [
            { text: L10n.t("Configuración de red e Internet"), icon: "lan", run: () => WindowFactory.create(null, {}, "network") },
            { text: L10n.t("Configuración de sonido"), icon: "volume_up", run: () => WindowFactory.create(null, {}, "system/sonido") },
            { text: L10n.t("Abrir mezclador de volumen"), icon: "tune", run: () => WindowFactory.create(null, {}, "system/sonido/sonido.apps") }
        ]);
    }

    function popup(screen: ShellScreen, x: real, entries: var): void {
        root.screen = screen;
        root.entries = entries;
        at = x;
        alive = open = true;
    }

    LazyLoader {
        active: root.alive

        Flyout {
            screen: root.screen
            open: root.open
            onDismissed: root.open = false
            onOpenChanged: {
                if (!open)
                    gone.start();
            }
            onKeyPressed: event => event.accepted = panel.key(event)

            MenuPanel {
                id: panel

                entries: root.entries
                bounds: parent
                x: Math.max(8, Math.min(root.at, parent.width - width - 8))
                y: parent.height - 60 - height
                onClosed: root.open = false
                Component.onCompleted: open = Qt.binding(() => root.open)
            }

            Timer {
                id: gone

                interval: 120
                onTriggered: root.alive = root.open
            }
        }
    }
}
