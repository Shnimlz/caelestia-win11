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
    readonly property var ready: list.filter(u => !held.includes(u.name) && !failed.includes(u))
    readonly property var waiting: list.filter(u => held.includes(u.name))
    // Los que no compilaron se apartan 3 días, o hasta que salga otra versión, para que no estorben a los demás.
    // shortcut: de un -git no se sabe qué cambió fuera de su repositorio, así que solo cuenta el tiempo
    readonly property var failed: list.filter(u => broken[u.name]?.new === u.new && Date.now() - broken[u.name].at < 3 * 86400000)
    property var broken: ({}) // paquete → { new, at }
    readonly property int count: ready.length
    property var held: [] // los de `retenidos`: actualizarlos rompería el shell

    function check(): void {
        if (checking)
            return;
        checking = true;
        query.reload();
    }

    function save(): void {
        state.setText(JSON.stringify({ at: checkedAt, list, broken }));
    }

    function retry(): void {
        broken = {};
        save();
    }

    Connections {
        function onEnded(): void {
            if (Paquetes.unbuilt.length === 0)
                return;
            const now = Object.assign({}, root.broken);
            for (const u of root.list)
                if (u.aur && Paquetes.unbuilt.includes(u.name))
                    now[u.name] = { new: u.new, at: Date.now() };
            root.broken = now;
            root.save();
        }

        target: Paquetes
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
                root.save();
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
                root.broken = s.broken ?? {};
                root.list = s.list;
            } catch (e) {}
        }
    }
}
