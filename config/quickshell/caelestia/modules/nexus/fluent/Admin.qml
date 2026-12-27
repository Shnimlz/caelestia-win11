import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Un ayudante que corre como administrador mientras se ve la página: órdenes y respuestas en JSON, una por línea
Scope {
    id: root

    required property string script
    property var first: ({}) // lo primero que se pide
    property var value: null
    property string error
    property bool busy
    readonly property bool running: proc.running

    signal answered(r: var)

    function start(): void {
        error = "";
        proc.running = true;
    }

    function send(o: var): void {
        busy = true;
        error = "";
        proc.write(JSON.stringify(o) + "\n");
    }

    Process {
        id: proc

        command: ["pkexec", "--disable-internal-agent", Quickshell.shellPath(root.script)]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const r = JSON.parse(line);
                root.busy = false;
                if (r.datos)
                    root.value = r.datos;
                root.error = r.ok ? "" : r.error;
                root.answered(r);
            }
        }
        onStarted: root.send(root.first)
        onExited: code => {
            root.busy = false;
            root.value = null;
            if (code === 126 || code === 127)
                root.error = L10n.t("No se cambió nada: se canceló la contraseña.");
        }
    }
}
