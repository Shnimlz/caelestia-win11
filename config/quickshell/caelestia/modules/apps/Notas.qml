pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent
import qs.modules.win11

// Bloc de notas: pestañas, buscar y reemplazar, ajuste de línea, zoom y barra de estado. Solo texto, como siempre:
// guarda lo que ves, con la misma codificación y los mismos fines de línea que tenía el archivo.
AppWindow {
    id: win

    readonly property string script: Quickshell.shellPath("modules/apps/archivo.py")
    property int current
    property int serial
    readonly property var tab: tabs.count > 0 ? pages.itemAt(current) : null
    readonly property var edit: tab?.area ?? null
    property var closing_: [] // pestañas por cerrar al salir
    readonly property var prefs: store.data
    readonly property bool wrap: prefs.wrap ?? true
    readonly property bool status: prefs.status ?? true
    property int zoom: 100

    function open(path = ""): void {
        // Una pestaña vacía sin tocar se aprovecha
        if (path && tab && !tab.path && !tab.dirty && edit.text === "")
            return tab.load(path);
        for (let i = 0; i < tabs.count; i++)
            if (path && pages.itemAt(i).path === path)
                return current = i;
        tabs.append({ file: path, key: serial++ });
        current = tabs.count - 1;
    }

    function close(i: int): void {
        const t = pages.itemAt(i);
        if (t.dirty) {
            current = i;
            unsaved.open = true;
            return;
        }
        tabs.remove(i);
        if (tabs.count === 0)
            Qt.quit();
        current = Math.max(0, Math.min(tabs.count - 1, i <= current ? current - 1 : current));
        if (quitting)
            quitNext();
    }

    property bool quitting
    function quitNext(): void {
        if (tabs.count > 0)
            close(tabs.count - 1);
        else
            Qt.quit();
    }

    function picker(save: bool, done: var): void {
        const p = pickerComp.createObject(win.contentItem, {
            request: {
                modo: save ? "guardar" : "abrir",
                titulo: save ? L10n.t("Guardar como") : L10n.t("Abrir"),
                carpeta: tab?.path ? tab.path.replace(/\/[^/]*$/, "") || "/" : "",
                nombre: save ? tab?.path.split("/").pop() || L10n.t("Sin título") + ".txt" : "",
                varios: !save,
                carpetas: false,
                aceptar: "",
                filtros: [{ nombre: L10n.t("Todos los archivos"), globs: ["*"] }, { nombre: L10n.t("Documentos de texto"), globs: ["*.txt"] }],
                filtro: 0,
                opciones: []
            }
        });
        p.chosen.connect(done);
    }

    function find(back = false): void {
        const q = finder.query;
        if (!q)
            return;
        const text = finder.exact ? edit.text : edit.text.toLowerCase();
        const w = finder.exact ? q : q.toLowerCase();
        let i = back ? text.lastIndexOf(w, edit.selectionStart - 1) : text.indexOf(w, edit.selectionEnd);
        if (back && edit.selectionStart === 0)
            i = -1;
        if (i < 0) // vuelve a empezar, como el de Windows
            i = back ? text.lastIndexOf(w) : text.indexOf(w);
        finder.missing = i < 0;
        if (i >= 0) {
            edit.select(i, i + q.length);
            tab.reveal();
        }
    }

    // Cambiar un trozo por otro son dos pasos para el editor. Se recuerda cómo quedó en medio, para que un solo
    // Ctrl+Z los deshaga los dos y nunca deje el texto a medias.
    property var halves: []
    function swap(from: int, to: int, text: string): void {
        edit.remove(from, to);
        halves = [...halves.slice(-50), edit.text];
        edit.insert(from, text);
    }

    function undo(): void {
        edit.undo();
        if (halves.includes(edit.text))
            edit.undo();
    }

    function replaceOne(): void {
        const same = finder.exact ? edit.selectedText === finder.query : edit.selectedText.toLowerCase() === finder.query.toLowerCase();
        if (finder.query && same) {
            const at = edit.selectionStart;
            swap(at, edit.selectionEnd, finder.other);
            edit.cursorPosition = at + finder.other.length;
        }
        find();
    }

    function replaceAll(): void {
        if (!finder.query)
            return;
        const re = new RegExp(finder.query.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), finder.exact ? "g" : "gi");
        const next = edit.text.replace(re, () => finder.other);
        if (next === edit.text)
            return finder.missing = true;
        swap(0, edit.length, next);
    }

    function stamp(): string {
        return new Date().toLocaleString(L10n.locale, Locale.ShortFormat);
    }

    icon: "caelestia-notas"
    title: `${tab?.dirty ? "*" : ""}${tab?.name ?? ""} - ${L10n.t("Bloc de notas")}`
    implicitWidth: 960
    implicitHeight: 660
    onClosing: {
        quitting = true;
        quitNext();
    }
    // `edit` todavía es el de la pestaña anterior cuando llega este aviso
    onEditChanged: Qt.callLater(() => edit?.forceActiveFocus())
    Component.onCompleted: open(Quickshell.env("CAELESTIA_ABRIR") ?? "")

    // --- Pestañas, en la barra de título
    bar: Row {
        anchors.bottom: parent.bottom
        height: 34
        spacing: 2

        Repeater {
            model: tabs

            Rectangle {
                id: chip

                required property int index
                readonly property var page: pages.count > index ? pages.itemAt(index) : null
                readonly property bool here: win.current === index

                width: Math.min(220, Math.max(110, (win.width - 260) / Math.max(1, tabs.count)))
                height: 34
                topLeftRadius: 8
                topRightRadius: 8
                color: here ? Fluent.solid : over.hovered ? Fluent.hover : "transparent"

                HoverHandler {
                    id: over
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: e => e.button === Qt.MiddleButton ? win.close(chip.index) : win.current = chip.index
                }
                StyledText {
                    x: 12
                    width: parent.width - 44
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.page?.name ?? ""
                    font: Fluent.font(12)
                    elide: Text.ElideRight
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 24
                    implicitHeight: 24
                    type: IconButton.Text
                    // Un punto: hay cambios sin guardar
                    icon: chip.page?.dirty && !over.hovered ? "circle" : "close"
                    iconSize: chip.page?.dirty && !over.hovered ? 8 : 13
                    onClicked: win.close(chip.index)
                }
            }
        }
        IconButton {
            implicitWidth: 34
            implicitHeight: 30
            type: IconButton.Text
            icon: "add"
            onClicked: win.open()
        }
    }

    ListModel {
        id: tabs
    }
    FileView {
        id: store

        property var data: {
            try {
                return JSON.parse(text() || "{}");
            } catch (e) {
                return {};
            }
        }

        function put(key: string, value: var): void {
            data = Object.assign({}, data, { [key]: value });
            setText(JSON.stringify(data));
        }

        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/caelestia/notepad.json`
        blockLoading: true
        printErrors: false
    }

    Item {
        id: keys

        anchors.fill: parent

        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            const shift = event.modifiers & Qt.ShiftModifier;
            const run = ({
                    [Qt.Key_N]: () => shift ? Quickshell.execDetached([Quickshell.shellPath("modules/apps/abre.sh"), "notas"]) : win.open(),
                    [Qt.Key_T]: () => win.open(),
                    [Qt.Key_O]: () => menus.openFile(),
                    [Qt.Key_S]: () => shift ? win.tab.saveAs() : win.tab.save(),
                    [Qt.Key_Z]: () => shift ? win.edit.redo() : win.undo(),
                    [Qt.Key_W]: () => win.close(win.current),
                    [Qt.Key_F]: () => finder.show(false),
                    [Qt.Key_H]: () => finder.show(true),
                    [Qt.Key_G]: () => goto_.open = true,
                    [Qt.Key_Tab]: () => win.current = (win.current + 1) % tabs.count,
                    [Qt.Key_Plus]: () => win.zoom = Math.min(500, win.zoom + 10),
                    [Qt.Key_Equal]: () => win.zoom = Math.min(500, win.zoom + 10),
                    [Qt.Key_Minus]: () => win.zoom = Math.max(10, win.zoom - 10),
                    [Qt.Key_0]: () => win.zoom = 100
                })[event.key];
            event.accepted = true;
            if (ctrl && run)
                run();
            else if (event.key === Qt.Key_F3)
                win.find(!!shift);
            else if (event.key === Qt.Key_F5)
                win.edit.insert(win.edit.cursorPosition, win.stamp());
            else if (event.key === Qt.Key_Escape && finder.visible)
                finder.hide();
            else
                event.accepted = false;
        }

        // --- Menús
        Rectangle {
            id: menuBar

            width: parent.width
            height: 38
            color: Fluent.solid

            Row {
                x: 6
                anchors.verticalCenter: parent.verticalCenter

                Menu {
                    text: L10n.t("Archivo")
                    entries: menus.file
                }
                Menu {
                    text: L10n.t("Editar")
                    entries: menus.edit
                }
                Menu {
                    text: L10n.t("Ver")
                    entries: menus.view
                }
            }
            IconButton {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                type: IconButton.Text
                icon: "text_fields"
                onClicked: font.open = true
            }
        }

        QtObject {
            id: menus

            readonly property var file: [
                { text: L10n.t("Nueva pestaña"), hint: "Ctrl+N", run: () => win.open() },
                { text: L10n.t("Nueva ventana"), hint: L10n.t("Ctrl+Mayús+N"), run: () => Quickshell.execDetached([Quickshell.shellPath("modules/apps/abre.sh"), "notas"]) },
                { text: L10n.t("Abrir…"), hint: "Ctrl+O", run: () => menus.openFile() },
                { text: L10n.t("Guardar"), hint: "Ctrl+S", run: () => win.tab.save() },
                { text: L10n.t("Guardar como…"), hint: L10n.t("Ctrl+Mayús+S"), run: () => win.tab.saveAs() },
                { separator: true },
                { text: L10n.t("Cerrar pestaña"), hint: "Ctrl+W", run: () => win.close(win.current) },
                { text: L10n.t("Salir"), run: () => win.closing() }
            ]
            readonly property var edit: [
                { text: L10n.t("Deshacer"), hint: "Ctrl+Z", enabled: win.edit?.canUndo ?? false, run: () => win.undo() },
                { text: L10n.t("Rehacer"), hint: "Ctrl+Y", enabled: win.edit?.canRedo ?? false, run: () => win.edit.redo() },
                { separator: true },
                { text: L10n.t("Cortar"), hint: "Ctrl+X", enabled: !!win.edit?.selectedText, run: () => win.edit.cut() },
                { text: L10n.t("Copiar"), hint: "Ctrl+C", enabled: !!win.edit?.selectedText, run: () => win.edit.copy() },
                { text: L10n.t("Pegar"), hint: "Ctrl+V", run: () => win.edit.paste() },
                { text: L10n.t("Eliminar"), hint: L10n.t("Supr"), enabled: !!win.edit?.selectedText, run: () => win.edit.remove(win.edit.selectionStart, win.edit.selectionEnd) },
                { separator: true },
                { text: L10n.t("Buscar"), hint: "Ctrl+F", run: () => finder.show(false) },
                { text: L10n.t("Buscar siguiente"), hint: "F3", run: () => win.find() },
                { text: L10n.t("Reemplazar"), hint: "Ctrl+H", run: () => finder.show(true) },
                { text: L10n.t("Ir a…"), hint: "Ctrl+G", run: () => goto_.open = true },
                { separator: true },
                { text: L10n.t("Seleccionar todo"), hint: "Ctrl+A", run: () => win.edit.selectAll() },
                { text: L10n.t("Hora y fecha"), hint: "F5", run: () => win.edit.insert(win.edit.cursorPosition, win.stamp()) },
                { separator: true },
                { text: L10n.t("Fuente"), run: () => font.open = true }
            ]
            readonly property var view: [
                { text: L10n.t("Zoom"), sub: [{ text: L10n.t("Acercar"), hint: "Ctrl++", run: () => win.zoom = Math.min(500, win.zoom + 10) }, { text: L10n.t("Alejar"), hint: "Ctrl+-", run: () => win.zoom = Math.max(10, win.zoom - 10) }, { text: L10n.t("Restaurar zoom predeterminado"), hint: "Ctrl+0", run: () => win.zoom = 100 }] },
                { text: L10n.t("Barra de estado"), checked: win.status, run: () => store.put("status", !win.status) },
                { text: L10n.t("Ajuste de línea"), checked: win.wrap, run: () => store.put("wrap", !win.wrap) }
            ]

            function openFile(): void {
                win.picker(false, paths => paths.forEach(p => win.open(p)));
            }
        }

        // --- Buscar y reemplazar
        Rectangle {
            id: finder

            property alias query: what.text
            property alias other: with_.text
            property bool exact
            property bool missing
            property bool replacing

            function show(replace: bool): void {
                if (win.edit.selectedText && !win.edit.selectedText.includes("\n"))
                    what.text = win.edit.selectedText;
                replacing = replace;
                visible = true;
                what.forceActiveFocus();
                what.selectAll();
            }

            function hide(): void {
                visible = false;
                win.edit.forceActiveFocus();
            }

            anchors.horizontalCenter: parent.horizontalCenter
            y: menuBar.height + 8
            z: 5
            width: Math.min(520, parent.width - 24)
            height: replacing ? 92 : 50
            visible: false
            radius: 8
            color: Fluent.flyout
            border.width: 1
            border.color: finder.missing ? Fluent.critical : Fluent.controlEdge

            RowLayout {
                x: 9
                y: 9
                width: parent.width - 18
                spacing: 4

                StyledTextField {
                    id: what

                    Layout.fillWidth: true
                    placeholderText: L10n.t("Buscar")
                    onTextChanged: finder.missing = false
                    Keys.onReturnPressed: e => win.find(!!(e.modifiers & Qt.ShiftModifier))
                }
                IconButton {
                    type: IconButton.Text
                    icon: "arrow_downward"
                    onClicked: win.find()
                }
                IconButton {
                    type: IconButton.Text
                    icon: "arrow_upward"
                    onClicked: win.find(true)
                }
                IconButton {
                    type: finder.exact ? IconButton.Tonal : IconButton.Text
                    icon: "match_case"
                    onClicked: finder.exact = !finder.exact
                }
                IconButton {
                    type: IconButton.Text
                    icon: "close"
                    onClicked: finder.hide()
                }
            }
            RowLayout {
                x: 9
                y: 50
                width: parent.width - 18
                spacing: 6
                visible: finder.replacing

                StyledTextField {
                    id: with_

                    Layout.fillWidth: true
                    placeholderText: L10n.t("Reemplazar")
                    Keys.onReturnPressed: win.replaceOne()
                }
                TextButton {
                    type: TextButton.Tonal
                    text: L10n.t("Reemplazar")
                    onClicked: win.replaceOne()
                }
                TextButton {
                    type: TextButton.Tonal
                    text: L10n.t("Reemplazar todo")
                    onClicked: win.replaceAll()
                }
            }
        }

        // --- Texto
        Repeater {
            id: pages

            model: tabs

            Rectangle {
                id: page

                required property int index
                required property string file
                property string path
                property string eol: "LF"
                property string cod: "UTF-8"
                property string saved // lo último guardado, para saber si hay cambios
                property var after: null // qué hacer cuando termine de guardar
                readonly property alias area: area
                readonly property bool dirty: area.text !== saved
                readonly property string name: path ? path.split("/").pop() : L10n.t("Sin título")

                function load(p: string): void {
                    path = p;
                    reader.exec([win.script, "leer", p]);
                }

                function save(then = null): void {
                    after = then;
                    if (!path)
                        return saveAs(then);
                    writer.body = area.text;
                    writer.exec([win.script, "guardar", path, eol, cod]);
                }

                function saveAs(then = null): void {
                    win.picker(true, p => {
                        path = p[0];
                        save(then);
                    });
                }

                function reveal(): void {
                    const r = area.cursorRectangle;
                    flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, r.y - flick.height / 2));
                }

                anchors.fill: parent
                anchors.topMargin: menuBar.height
                anchors.bottomMargin: bar_.visible ? bar_.height : 0
                visible: win.current === index
                enabled: visible // que no se escriba en una pestaña que no se ve
                color: Fluent.solid
                Component.onCompleted: {
                    if (file)
                        load(file);
                }

                Process {
                    id: reader

                    stdout: StdioCollector {
                        onStreamFinished: {
                            if (!text)
                                return;
                            const r = JSON.parse(text);
                            page.eol = r.eol;
                            page.cod = r.cod;
                            page.saved = r.texto;
                            area.text = r.texto;
                            // Un clásico: si la primera línea es .LOG, apunta la fecha cada vez que se abre
                            if (/^\.LOG(\n|$)/.test(r.texto)) {
                                area.insert(area.length, `\n${win.stamp()}\n`);
                                area.cursorPosition = area.length;
                            }
                        }
                    }
                    stderr: StdioCollector {
                        onStreamFinished: {
                            const why = text.trim();
                            // Un archivo que aún no existe se crea al guardar
                            if (why && !/No such file/.test(why)) {
                                page.path = "";
                                fail.show(({ grande: L10n.t("El archivo es demasiado grande para el Bloc de notas."), binario: L10n.t("No es un archivo de texto."), permiso: L10n.t("No tienes permiso para leerlo.") })[why] ?? why);
                            }
                        }
                    }
                }
                Process {
                    id: writer

                    property string body

                    stdinEnabled: true
                    onStarted: {
                        write(body);
                        stdinEnabled = false; // fin del texto
                    }
                    stderr: StdioCollector {
                        id: why
                    }
                    onExited: code => {
                        stdinEnabled = true;
                        if (code === 0) {
                            page.saved = body;
                            page.after?.();
                        } else {
                            win.quitting = false;
                            fail.show(({ "no-cabe": L10n.t("Hay caracteres que no existen en ANSI. Guárdalo como UTF-8."), permiso: L10n.t("No tienes permiso para guardar ahí.") })[why.text.trim()] ?? why.text.trim());
                        }
                        page.after = null;
                    }
                }

                Flickable {
                    id: flick

                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: win.wrap ? width : Math.max(width, area.implicitWidth)
                    contentHeight: Math.max(height, area.implicitHeight)

                    Basic.ScrollBar.vertical: Basic.ScrollBar {}
                    Basic.ScrollBar.horizontal: Basic.ScrollBar {}

                    Basic.TextArea.flickable: Basic.TextArea {
                        id: area

                        padding: 12
                        textFormat: TextEdit.PlainText
                        wrapMode: win.wrap ? TextEdit.Wrap : TextEdit.NoWrap
                        color: Fluent.text
                        selectionColor: Fluent.accent
                        selectedTextColor: Fluent.onAccent
                        selectByMouse: true
                        persistentSelection: true
                        tabStopDistance: 8 * metrics.averageCharacterWidth
                        font.family: win.prefs.family || "Cascadia Mono, Consolas, monospace"
                        font.pixelSize: Math.max(4, Math.round((win.prefs.size ?? 14) * win.zoom / 100))
                        background: null
                        Keys.forwardTo: [keys]

                        FontMetrics {
                            id: metrics

                            font: area.font
                        }
                        WheelHandler {
                            acceptedModifiers: Qt.ControlModifier
                            onWheel: e => win.zoom = Math.max(10, Math.min(500, win.zoom + (e.angleDelta.y > 0 ? 10 : -10)))
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            cursorShape: Qt.IBeamCursor
                            onClicked: e => ctx.popup(area, e.x, e.y, [...menus.edit.slice(0, 7), { separator: true }, menus.edit[12]])
                        }
                    }
                }
                DropArea {
                    anchors.fill: parent
                    onDropped: d => {
                        if (d.hasUrls)
                            d.urls.forEach(u => win.open(decodeURIComponent(String(u).replace(/^file:\/\//, ""))));
                    }
                }
            }
        }

        // --- Estado
        Rectangle {
            id: bar_

            readonly property int line: win.edit ? win.edit.text.slice(0, win.edit.cursorPosition).split("\n").length : 1
            readonly property int col: win.edit ? win.edit.cursorPosition - win.edit.text.lastIndexOf("\n", win.edit.cursorPosition - 1) : 1

            anchors.bottom: parent.bottom
            width: parent.width
            height: 30
            visible: win.status
            color: Fluent.solid

            Rectangle {
                width: parent.width
                height: 1
                color: Fluent.divider
            }
            Row {
                anchors.fill: parent
                anchors.leftMargin: 14
                spacing: 0

                Cell {
                    width: parent.width - 420
                    text: `${L10n.t("Ln %1, Col %2").arg(bar_.line).arg(bar_.col)}    ${win.edit?.selectedText ? L10n.t("%1 de %2 caracteres").arg(win.edit.selectedText.length).arg(win.edit.length) : L10n.n(win.edit?.length ?? 0, "%1 carácter", "%1 caracteres")}`
                }
                Cell {
                    width: 80
                    text: `${win.zoom}%`
                }
                Cell {
                    width: 170
                    text: ({ CRLF: "Windows (CRLF)", LF: "Unix (LF)", CR: "Macintosh (CR)" })[win.tab?.eol] ?? ""
                    onClicked: win.tab.eol = win.tab.eol === "CRLF" ? "LF" : "CRLF"
                }
                Cell {
                    width: 150
                    text: win.tab?.cod ?? ""
                    onClicked: ctx.popup(this, 0, -170, ["UTF-8", "UTF-8 con BOM", "UTF-16 LE", "UTF-16 BE", "ANSI"].map(c => ({ text: c, radio: true, checked: win.tab.cod === c, run: () => win.tab.cod = c })))
                }
            }
        }
    }

    ContextMenu {
        id: ctx

        onClosed: win.edit?.forceActiveFocus()
    }

    ContentDialog {
        id: unsaved

        title: L10n.t("Bloc de notas")
        message: L10n.t("¿Quieres guardar los cambios de %1?").arg(win.tab?.name ?? "")
        acceptLabel: L10n.t("Guardar")
        cancelLabel: L10n.t("Cancelar")
        onAccepted: {
            const i = win.current;
            win.tab.save(() => win.close(i));
        }
        onCancelled: win.quitting = false
        content: LinkText {
            text: L10n.t("No guardar")
            onClicked: {
                unsaved.open = false;
                win.tab.saved = win.edit.text;
                win.close(win.current);
            }
        }
    }
    ContentDialog {
        id: fail

        function show(text: string): void {
            message = text;
            open = true;
        }

        title: L10n.t("Bloc de notas")
        acceptLabel: L10n.t("Aceptar")
        cancelLabel: ""
    }
    ContentDialog {
        id: goto_

        property int line

        title: L10n.t("Ir a la línea")
        acceptLabel: L10n.t("Ir a")
        acceptAllowed: line > 0
        onAccepted: {
            const lines = win.edit.text.split("\n");
            win.edit.cursorPosition = lines.slice(0, Math.min(line, lines.length) - 1).join("\n").length + (line > 1 ? 1 : 0);
            win.tab.reveal();
            win.edit.forceActiveFocus();
        }
        content: StyledTextField {
            placeholderText: String(bar_.line)
            validate: /^\d+$/
            onTextChanged: goto_.line = Number(text) || 0
            Component.onCompleted: forceActiveFocus()
        }
    }
    ContentDialog {
        id: font

        title: L10n.t("Fuente")
        acceptLabel: L10n.t("Aceptar")
        cancelLabel: ""
        contentHeight: 320
        content: ColumnLayout {
            spacing: 8

            StyledTextField {
                id: q

                Layout.fillWidth: true
                placeholderText: L10n.t("Buscar una fuente")
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: Qt.fontFamilies().filter(f => f.toLowerCase().includes(q.text.toLowerCase()))
                delegate: Item {
                    id: row

                    required property string modelData

                    width: ListView.view?.width ?? 0
                    height: 32

                    StateLayer {
                        manualHoverOverride: (win.prefs.family ?? "") === row.modelData
                        onClicked: store.put("family", row.modelData)
                    }
                    Text {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData
                        color: Fluent.text
                        font.family: row.modelData
                        font.pixelSize: 14
                    }
                }
            }
            StepperRow {
                Layout.fillWidth: true
                label: L10n.t("Tamaño")
                from: 6
                to: 72
                value: win.prefs.size ?? 14
                onMoved: v => store.put("size", v)
            }
        }
    }

    Component {
        id: pickerComp

        Item {
            id: over

            property var request

            signal chosen(paths: var)

            anchors.fill: parent
            z: 200

            Rectangle {
                anchors.fill: parent
                color: Fluent.mica
            }
            FilePickerView {
                anchors.fill: parent
                win: win
                request: over.request
                onDone: paths => {
                    if (paths.length)
                        over.chosen(paths);
                    else
                        win.quitting = false;
                    over.destroy();
                    win.edit.forceActiveFocus();
                }
            }
        }
    }

    // Al cerrar un cuadro se sigue escribiendo donde se estaba
    readonly property bool asking: unsaved.open || fail.open || goto_.open || font.open
    onAskingChanged: {
        if (!asking)
            edit?.forceActiveFocus();
    }

    component Menu: Item {
        id: menu

        property string text
        property var entries

        width: caption.implicitWidth + 22
        height: 30

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: spot.containsMouse ? Fluent.hover : "transparent"
        }
        StyledText {
            id: caption

            anchors.centerIn: parent
            text: menu.text
            font: Fluent.font(13)
        }
        MouseArea {
            id: spot

            anchors.fill: parent
            hoverEnabled: true
            onClicked: ctx.popup(menu, 0, menu.height + 2, menu.entries)
        }
    }

    component Cell: Item {
        id: cell

        property string text

        signal clicked

        height: 30

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 12
            text: cell.text
            font: Fluent.font(12)
            color: Fluent.text2
            elide: Text.ElideRight
        }
        MouseArea {
            anchors.fill: parent
            onClicked: cell.clicked()
        }
    }
}
