pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.modules.nexus.fluent

// Cuadros de «Abrir» y «Guardar como» que piden los programas a través del portal (nexus/selector.py)
Singleton {
    id: root

    property var windows: ({}) // id → ventana

    function show(path: string): void {
        const reader = readerComp.createObject(root, { path: path });
        let req;
        try {
            req = JSON.parse(reader.text());
        } finally {
            reader.destroy();
        }
        const win = windowComp.createObject(root, { request: req, answerPath: path.replace(/\.json$/, ".respuesta") });
        windows[req.id] = win;
    }

    function cancel(id: string): void {
        windows[id]?.drop();
    }

    Component {
        id: readerComp

        FileView {
            blockLoading: true
        }
    }

    Component {
        id: windowComp

        FloatingWindow {
            id: win

            required property var request
            required property string answerPath
            property bool answered

            function answer(paths: var, filter = -1, choices = ({})): void {
                if (answered)
                    return;
                answered = true;
                out.setText(JSON.stringify({ rutas: paths, filtro: filter, opciones: choices }));
            }

            function drop(): void { // el programa ya no espera respuesta
                answered = true;
                destroy();
            }

            color: Fluent.mica
            title: request.titulo || (request.modo === "guardar" ? L10n.t("Guardar como") : L10n.t("Abrir"))
            implicitWidth: 940
            implicitHeight: 600
            minimumSize.width: 620
            minimumSize.height: 420
            contentItem.Tokens.screen: "Windows11"

            onVisibleChanged: {
                if (!visible)
                    answer([]);
            }
            Component.onDestruction: delete root.windows[request.id]

            FileView {
                id: out

                path: win.answerPath
                atomicWrites: true
                printErrors: false
                onSaved: win.destroy()
                onSaveFailed: win.destroy()
            }

            FilePickerView {
                anchors.fill: parent
                win: win
                request: win.request
                onDone: (paths, filter, choices) => win.answer(paths, filter, choices)
            }
        }
    }
}
