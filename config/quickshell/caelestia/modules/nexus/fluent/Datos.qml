import QtQuick
import Quickshell
import Quickshell.Io

// Una lectura de `datos.sh`. `value` es null hasta la primera respuesta.
Scope {
    id: root

    property string cmd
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

        command: [Quickshell.shellPath("modules/nexus/datos.sh"), root.cmd]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.value = JSON.parse(text);
                } catch (e) {
                    console.warn("Configuración: datos.sh", root.cmd, "no devolvió JSON");
                    root.value = null;
                }
                root.loaded();
            }
        }
    }
}
