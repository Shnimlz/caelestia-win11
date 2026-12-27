pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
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
    readonly property int count: list.length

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

    Datos {
        cmd: "reinicio"
        onLoaded: root.needsReboot = value?.reiniciar ?? false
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
