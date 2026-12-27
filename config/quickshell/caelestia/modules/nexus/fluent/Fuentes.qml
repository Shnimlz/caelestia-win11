pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Fuentes instaladas y su instalación. Una recién instalada se carga aquí mismo: Qt no se entera de las nuevas
// hasta reiniciar el programa.
Singleton {
    id: root

    readonly property var list: data.value ?? []
    readonly property bool ready: data.value !== null
    readonly property bool busy: install.running
    property var fresh: [] // familias recién instaladas
    property var results: []
    property string selected
    readonly property var current: list.find(f => f.n === selected) ?? null

    signal removed

    function add(urls: var): void {
        const files = urls.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, ""))).filter(f => f.startsWith("/"));
        if (files.length === 0 || install.running)
            return;
        results = [];
        install.exec([Quickshell.shellPath("modules/nexus/fuentes.sh"), "instalar", ...files]);
    }

    function remove(font: var): void {
        uninstall.exec([Quickshell.shellPath("modules/nexus/fuentes.sh"), "quitar", ...font.a]);
    }

    function reload(): void {
        data.reload();
    }

    Datos {
        id: data

        script: "modules/nexus/equipo.py"
        cmd: "fuentes"
    }

    Process {
        id: install

        stdout: StdioCollector {
            onStreamFinished: {
                root.results = text.split("\n").filter(l => l).map(l => l.split("\t")).map(v => ({ state: v[0], name: v[1], file: v[2] }));
                const names = root.results.filter(r => r.state === "ok").map(r => r.name);
                root.fresh = [...new Set([...names, ...root.fresh])];
                data.reload();
            }
        }
    }

    Process {
        id: uninstall

        onExited: {
            data.reload();
            root.removed();
        }
    }

    Instantiator {
        model: root.results.filter(r => r.state === "ok")

        FontLoader {
            required property var modelData

            source: `file://${modelData.file}`
        }
    }
}
