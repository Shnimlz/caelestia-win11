pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Aplicaciones recomendadas (apps.py). Aquí, y no en la página, para que cerrar Configuración no corte una descarga.
Singleton {
    id: root

    readonly property var list: data.value ?? []
    readonly property bool busy: data.busy
    readonly property bool running: proc.running
    property var steps: ({}) // app → { paso, pct, van, size, error }

    function check(): void {
        data.args = [];
        data.reload();
    }

    function install(apps: var): void {
        steps = apps.reduce((o, a) => Object.assign(o, { [a]: { paso: "espera", pct: 0 } }), {});
        proc.exec([Quickshell.shellPath("modules/nexus/apps.py"), "instalar", ...apps]);
    }

    function remove(app: string): void {
        steps = {};
        proc.exec([Quickshell.shellPath("modules/nexus/apps.py"), "quitar", app]);
    }

    Datos {
        id: data

        auto: false
        script: "modules/nexus/apps.py"
        cmd: "lista"
    }

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line);
                    root.steps = Object.assign({}, root.steps, { [s.app]: s });
                } catch (e) {}
            }
        }
        onExited: data.reload()
    }
}
