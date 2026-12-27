pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

// Versión de estos dots y sus actualizaciones (modules/nexus/dots.sh)
Singleton {
    id: root

    readonly property var local: state.value ?? ({ version: "", commit: "", fecha: 0, repo: "", cambiados: [], ultima: null })
    readonly property var remote: query.value
    readonly property bool checking: query.busy
    readonly property bool known: remote !== null && remote.error === ""
    readonly property bool available: known && remote.paquete.url !== "" && remote.version !== local.version && remote.commit !== local.commit && remote.fecha > local.fecha
    readonly property string step: progress?.paso ?? ""
    readonly property bool running: ["descarga", "comprueba", "instala", "reinicia"].includes(step) && Date.now() / 1000 - (progress?.cuando ?? 0) < 400
    property var progress: null

    function check(): void {
        state.reload();
        query.reload();
    }

    function install(): void {
        progress = { paso: "descarga", cuando: Date.now() / 1000 };
        Quickshell.execDetached([Quickshell.shellPath("modules/nexus/dots.sh"), "instalar"]);
    }

    function dismiss(): void {
        progress = null;
        file.setText("null");
    }

    Datos {
        id: state

        script: "modules/nexus/dots.sh"
        cmd: "estado"
    }

    Datos {
        id: query

        auto: false
        script: "modules/nexus/dots.sh"
        cmd: "buscar"
    }

    FileView {
        id: file

        path: `${Paths.state}/dots-win11.json`
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.progress = JSON.parse(text());
            } catch (e) {}
        }
    }
}
