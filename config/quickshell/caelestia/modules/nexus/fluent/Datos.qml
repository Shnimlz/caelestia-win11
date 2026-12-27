import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Una lectura de `datos.sh` (o de otro script con la misma forma). `value` es null hasta la primera respuesta.
Scope {
    id: root

    property string cmd
    property list<string> args
    property string script: "modules/nexus/datos.sh"
    property var value: null
    property bool auto: true
    readonly property bool busy: proc.running

    signal loaded

    function reload(): void {
        proc.running = false;
        proc.running = true;
    }

    Component.onCompleted: {
        if (auto)
            reload();
    }

    Process {
        id: proc

        command: [Quickshell.shellPath(root.script), root.cmd, ...root.args]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim()) // se canceló para volver a leer
                    return;
                try {
                    root.value = JSON.parse(text);
                } catch (e) {
                    console.warn("Configuración:", root.script, root.cmd, "no devolvió JSON");
                    root.value = null;
                }
                root.loaded();
            }
        }
    }
}
