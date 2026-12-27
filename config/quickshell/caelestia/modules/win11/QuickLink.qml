pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.taskmgr

// Menú de vínculos rápidos (Win+X, o clic derecho en Inicio). Cada entrada tiene su letra subrayada.
Singleton {
    id: root

    property bool open
    property bool alive // sigue a la vista mientras se desvanece
    property Item startItem: null // el botón de Inicio, para salir encima de él
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]

    function toggle(): void {
        if (!open) {
            const st = ShellState.forActive();
            if (st)
                st.launcher = false;
        }
        open = !open;
    }

    function settings(page: string): void {
        WindowFactory.create(null, {}, page);
    }

    function terminal(...args): void {
        Quickshell.execDetached([...GlobalConfig.general.apps.terminal, ...args]);
    }

    readonly property var entries: [
        { text: L10n.t("Aplicaciones &instaladas"), run: () => root.settings("apps/apps.instaladas") },
        { text: L10n.t("&Opciones de energía"), run: () => root.settings("system/energia") },
        { text: L10n.t("&Visor de eventos"), run: () => root.settings("system/eventos") },
        { text: L10n.t("&Sistema"), run: () => root.settings("system/acerca") },
        { text: L10n.t("Administrador de &dispositivos"), run: () => root.settings("devices/dispositivos") },
        { text: L10n.t("Conexiones de &red"), run: () => root.settings("network/red.estado") },
        { text: L10n.t("Administración de dis&cos"), run: () => root.settings("system/almacenamiento") },
        { text: L10n.t("Servicios del e&quipo"), run: () => TaskManager.show("services") },
        { text: L10n.t("&Terminal"), run: () => root.terminal() },
        { text: L10n.t("Terminal (&administrador)"), run: () => root.terminal("-e", "sudo", "-i") },
        { separator: true },
        { text: L10n.t("Ad&ministrador de tareas"), run: () => TaskManager.show() },
        { text: L10n.t("Co&nfiguración"), run: () => root.settings("home") },
        { text: L10n.t("Exp&lorador de archivos"), run: () => Quickshell.execDetached(["xdg-open", Quickshell.env("HOME")]) },
        { text: L10n.t("&Buscar"), run: () => {
                const st = ShellState.forActive();
                if (st)
                    st.launcher = true;
            } },
        { text: L10n.t("Ejec&utar"), run: () => RunDialog.show(false) },
        { separator: true },
        { text: L10n.t("A&pagar o cerrar sesión"), sub: Sesion.entries.map(e => ({ text: e.text, run: e.run })) },
        { text: L10n.t("&Escritorio"), enabled: Hooks.hasFunction("aero.desktop"), run: () => Hooks.call("aero.desktop") }
    ]

    onOpenChanged: {
        if (open)
            alive = true;
        else
            gone.restart();
    }

    Timer {
        id: gone

        interval: 140
        onTriggered: root.alive = root.open
    }

    LazyLoader {
        active: root.alive

        Flyout {
            screen: root.screen
            open: root.open
            onDismissed: root.open = false
            onKeyPressed: event => event.accepted = panel.key(event)

            MenuPanel {
                id: panel

                readonly property point at: root.startItem?.mapToItem(null, 0, 0) ?? Qt.point(12, 0)

                entries: root.entries
                accelerators: true
                minWidth: 250
                bounds: parent
                x: Math.max(8, Math.min(at.x - 8, parent.width - width - 8))
                y: parent.height - 60 - height
                onClosed: root.open = false
                Component.onCompleted: open = Qt.binding(() => root.open)

                transform: Translate {
                    y: panel.open ? 0 : 40

                    Behavior on y {
                        NumberAnimation {
                            duration: 220
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }
}
