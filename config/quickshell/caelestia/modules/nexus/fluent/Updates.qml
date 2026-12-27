pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

// Estado de Linux Update. Se conserva al cerrar la ventana y entre sesiones (solo el resultado).
Singleton {
    id: root

    property var list: []
    property string error
    property real checkedAt: 0
    property bool needsReboot
    property bool checking
    readonly property bool checked: checkedAt > 0
    readonly property var ready: list.filter(u => !held.includes(u.name))
    readonly property var waiting: list.filter(u => held.includes(u.name))
    readonly property int count: ready.length
    property var held: [] // los de `retenidos`: actualizarlos rompería el shell

    function check(): void {
        if (checking)
            return;
        checking = true;
        query.reload();
    }

    Datos {
        id: query

        cmd: "actualizaciones"
        auto: false
        onLoaded: {
            root.checking = false;
            if (!value)
                return;
            root.error = value.error;
            root.list = value.lista;
            root.needsReboot = value.reiniciar;
            if (!value.error) {
                root.checkedAt = Date.now();
                state.setText(JSON.stringify({ at: root.checkedAt, list: root.list }));
            }
        }
    }

    // Si se han instalado o quitado paquetes fuera de aquí, la lista guardada ya no vale
    function refreshIfStale(): void {
        probe.wanted = true;
        probe.reload();
    }

    Datos {
        id: probe

        property bool wanted

        cmd: "reinicio"
        onLoaded: {
            root.needsReboot = value?.reiniciar ?? false;
            if (wanted && root.checked && (value?.cambio ?? 0) * 1000 > root.checkedAt)
                root.check();
            wanted = false;
        }
    }

    FileView {
        path: Quickshell.shellPath("modules/nexus/retenidos")
        printErrors: false
        onLoaded: root.held = text().split("\n").map(l => l.replace(/#.*/, "").trim()).filter(l => l)
    }

    FileView {
        id: state

        path: `${Paths.state}/linux-update.json`
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(text());
                root.checkedAt = s.at;
                root.list = s.list;
            } catch (e) {}
        }
    }
}
