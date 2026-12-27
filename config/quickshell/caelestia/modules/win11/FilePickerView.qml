pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.nexus
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Cuadro de archivos de Windows 11: ruta con migas, panel de sitios, detalles o iconos grandes con vista
// previa, y abajo el nombre y el tipo. Se le pueden soltar archivos desde el explorador.
Item {
    id: root

    required property var request
    property var win
    readonly property bool saving: request.modo === "guardar"
    readonly property bool folders: request.carpetas
    readonly property bool several: request.varios
    readonly property string home: Quickshell.env("HOME")

    property string dir: request.carpeta || prefs.last || home
    property var trail: [] // para volver atrás
    property var ahead: []
    property var picked: [] // nombres elegidos en esta carpeta
    property int anchor: -1
    property string query
    property int filter: request.filtro ?? 0
    property var choices: (request.opciones ?? []).reduce((o, c) => Object.assign(o, { [c.id]: c.valor || c.valores[0]?.value || "false" }), {})
    readonly property bool hidden: prefs.hidden ?? false
    // Si solo se piden imágenes, se empieza con miniaturas
    readonly property bool photos: request.filtros.length > 0 && request.filtros[0].globs.every(g => /\.(png|jpe?g|jpe|webp|gif|bmp|svg|avif|heic|heif|tiff?|jxl|ico)$/i.test(g))
    readonly property bool big: (prefs.view ?? (photos ? "iconos" : "detalles")) === "iconos"
    readonly property var prefs: store.data

    signal done(paths: var, filter: int, choices: var)

    function go(path: string, remember = true): void {
        path = path.replace(/(.)\/+$/, "$1");
        if (path === dir)
            return;
        if (remember) {
            trail = [...trail, dir];
            ahead = [];
        }
        picked = [];
        anchor = -1;
        search.text = "";
        dir = path;
    }

    function up(): void {
        if (dir !== "/")
            go(dir.replace(/\/[^/]+$/, "") || "/");
    }

    function back(): void {
        if (!trail.length)
            return;
        const to = trail[trail.length - 1];
        trail = trail.slice(0, -1);
        ahead = [...ahead, dir];
        go(to, false);
    }

    function forward(): void {
        if (!ahead.length)
            return;
        const to = ahead[ahead.length - 1];
        ahead = ahead.slice(0, -1);
        trail = [...trail, dir];
        go(to, false);
    }

    function join(name: string): string {
        return name.startsWith("/") ? name : name.startsWith("~") ? name.replace("~", home) : `${dir === "/" ? "" : dir}/${name}`;
    }

    function choose(i: int, mods: int): void {
        const name = files.get(i, "fileName");
        const isDir = files.get(i, "fileIsDir");
        if (isDir && !folders) {
            picked = [];
            cursor = i;
            anchor = i;
            return;
        }
        if (several && mods & Qt.ShiftModifier && anchor >= 0) {
            const list = [];
            for (let k = Math.min(anchor, i); k <= Math.max(anchor, i); k++)
                if (files.get(k, "fileIsDir") === folders)
                    list.push(files.get(k, "fileName"));
            picked = list;
        } else if (several && mods & Qt.ControlModifier) {
            picked = picked.includes(name) ? picked.filter(n => n !== name) : [...picked, name];
            anchor = i;
        } else {
            picked = [name];
            anchor = i;
        }
        cursor = i;
        field.text = picked.length === 1 ? picked[0] : picked.map(n => `"${n}"`).join(" ");
    }

    function openAt(i: int): void {
        if (i < 0 || i >= files.count)
            return;
        if (files.get(i, "fileIsDir")) {
            go(files.get(i, "filePath"));
        } else {
            picked = [files.get(i, "fileName")];
            field.text = picked[0];
            accept();
        }
    }

    function finish(paths: var): void {
        store.set("last", folders && !saving ? paths[0] : paths[0].replace(/\/[^/]+$/, "") || "/");
        done(paths, request.filtros.length ? filter : -1, choices);
    }

    function accept(): void {
        const text = field.text.trim();
        if (folders) {
            finish(picked.length ? picked.map(join) : [text && text !== dir.split("/").pop() ? join(text) : dir]);
            return;
        }
        if (!text)
            return;
        const names = !saving && /^".*"$/.test(text) ? text.slice(1, -1).split(/"\s+"/) : [text];
        if (names.some(n => /^\.\.?$/.test(n)))
            return go(join(names[0]).replace(/\/[^/]+\/\.\.$/, "") || "/");
        test.paths = names.map(join);
        // Sin extensión al guardar, se pone la del tipo elegido
        const glob = request.filtros[filter]?.globs.find(g => /^\*\.[A-Za-z0-9.]+$/.test(g));
        if (saving && glob && request.filtros[filter].globs.length <= 4 && !/\.[A-Za-z0-9]{1,8}$/.test(test.paths[0]))
            test.paths = [test.paths[0] + glob.slice(1)];
        test.exec(["sh", "-c", 'for f; do if [ -d "$f" ]; then echo d; elif [ -e "$f" ]; then echo f; elif [ -d "$(dirname -- "$f")" ]; then echo n; else echo x; fi; done', "_", ...test.paths]);
    }

    property int cursor: -1

    Tokens.screen: "Windows11"
    focus: true
    onDirChanged: cursor = -1
    Component.onCompleted: {
        field.text = request.nombre || "";
        if (saving) {
            field.forceActiveFocus();
            const dot = field.text.lastIndexOf(".");
            field.select(0, dot > 0 ? dot : field.text.length);
        } else {
            view.item?.forceActiveFocus();
        }
    }

    Keys.onPressed: event => {
        event.accepted = true;
        const cols = big ? Math.max(1, view.item?.columns ?? 1) : 1;
        const move = d => {
            const to = Math.max(0, Math.min(files.count - 1, cursor + d));
            choose(to, event.modifiers & Qt.ShiftModifier);
            view.item?.reveal(to);
        };
        if (event.key === Qt.Key_Escape)
            done([], -1, {});
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            cursor >= 0 && files.get(cursor, "fileIsDir") && !picked.length ? openAt(cursor) : accept();
        else if (event.key === Qt.Key_Backspace || (event.key === Qt.Key_Up && event.modifiers & Qt.AltModifier))
            up();
        else if (event.key === Qt.Key_Left && event.modifiers & Qt.AltModifier)
            back();
        else if (event.key === Qt.Key_Right && event.modifiers & Qt.AltModifier)
            forward();
        else if (event.key === Qt.Key_Down)
            move(cols);
        else if (event.key === Qt.Key_Up)
            move(-cols);
        else if (event.key === Qt.Key_Right && big)
            move(1);
        else if (event.key === Qt.Key_Left && big)
            move(-1);
        else if (event.key === Qt.Key_H && event.modifiers & Qt.ControlModifier)
            store.set("hidden", !hidden);
        else if (event.key === Qt.Key_F && event.modifiers & Qt.ControlModifier)
            search.forceActiveFocus();
        else if (event.key === Qt.Key_L && event.modifiers & Qt.ControlModifier)
            crumbs.edit();
        else if (event.key === Qt.Key_A && event.modifiers & Qt.ControlModifier && several) {
            anchor = 0;
            choose(files.count - 1, Qt.ShiftModifier);
        } else if (event.text && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
            // Escribir salta al primero que empiece así
            jump.typed += event.text.toLowerCase();
            jump.restart();
            for (let i = 0; i < files.count; i++)
                if (files.get(i, "fileName").toLowerCase().startsWith(jump.typed)) {
                    choose(i, 0);
                    view.item?.reveal(i);
                    break;
                }
        } else
            event.accepted = false;
    }

    Timer {
        id: jump

        property string typed

        interval: 900
        onTriggered: typed = ""
    }

    // Vista, ocultos y última carpeta
    FileView {
        id: store

        property var data: {
            try {
                return JSON.parse(text() || "{}");
            } catch (e) {
                return {};
            }
        }

        function set(key: string, value: var): void {
            data = Object.assign({}, data, { [key]: value });
            setText(JSON.stringify(data));
        }

        path: `${Paths.state}/file-picker.json`
        blockLoading: true
        printErrors: false
    }

    Process {
        id: test

        property var paths: []

        stdout: StdioCollector {
            onStreamFinished: {
                const kinds = text.trim().split("\n");
                if (kinds[0] === "d" && test.paths.length === 1)
                    root.go(test.paths[0]);
                else if (kinds.includes("x") || (!root.saving && kinds.some(k => k !== "f")))
                    missing.open = true;
                else if (root.saving && kinds[0] === "f")
                    replace.open = true;
                else
                    root.finish(test.paths);
            }
        }
    }

    Process {
        id: places

        running: true
        // Marcadores de GTK y unidades montadas
        command: ["sh", "-c", `cat "\${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/bookmarks" 2>/dev/null; echo ---; findmnt -rno TARGET,LABEL,SIZE --real | grep -E '^/(mnt|media|run/media)/'`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [marks, drives] = text.split("---\n");
                side.marks = marks.split("\n").filter(l => l.startsWith("file:///")).map(l => {
                    const i = l.indexOf(" ");
                    const path = decodeURIComponent((i < 0 ? l : l.slice(0, i)).slice(7));
                    return { path: path, name: i < 0 ? path.split("/").pop() : l.slice(i + 1), icon: "folder" };
                });
                side.drives = [{ path: "/", name: L10n.t("Sistema (/)"), icon: "hard_drive" }, ...(drives ?? "").split("\n").filter(l => l).map(l => {
                    const path = l.split(" ")[0].replace(/\\x20/g, " ");
                    return { path: path, name: path.split("/").pop(), icon: "hard_drive" };
                })];
            }
        }
    }

    FolderListModel {
        id: files

        folder: `file://${root.dir.split("/").map(encodeURIComponent).join("/")}`
        showDirs: true
        showDirsFirst: true
        showFiles: !root.folders
        showHidden: root.hidden
        caseSensitive: false
        nameFilters: {
            const g = root.request.filtros[root.filter]?.globs ?? ["*"];
            const q = root.query.replace(/[[\]*?]/g, "?");
            return q ? g.map(x => x === "*" ? `*${q}*` : `*${q}${x}`) : g;
        }
        sortField: ({ nombre: FolderListModel.Name, fecha: FolderListModel.Time, tipo: FolderListModel.Type, size: FolderListModel.Size })[root.prefs.sort ?? "nombre"]
        sortReversed: root.prefs.reversed ?? false
    }

    ContentDialog {
        id: replace

        title: L10n.t("Confirmar Guardar como")
        message: L10n.t("%1 ya existe.\n¿Quieres reemplazarlo?").arg(test.paths[0]?.split("/").pop() ?? "")
        acceptLabel: L10n.t("Sí")
        cancelLabel: L10n.t("No")
        accentCancel: true
        onAccepted: root.finish(test.paths)
    }
    ContentDialog {
        id: missing

        title: root.request.titulo || L10n.t("Abrir")
        message: L10n.t("%1\nNo se encuentra el archivo. Comprueba el nombre e inténtalo de nuevo.").arg(field.text)
        acceptLabel: L10n.t("Aceptar")
        cancelLabel: ""
    }
    ContentDialog {
        id: create

        property string name

        title: L10n.t("Nueva carpeta")
        acceptLabel: L10n.t("Crear")
        acceptAllowed: name.trim() !== "" && !name.includes("/")
        onAccepted: make.exec(["mkdir", "--", root.join(name.trim())])
        content: StyledTextField {
            text: L10n.t("Nueva carpeta")
            onTextChanged: create.name = text
            Component.onCompleted: {
                forceActiveFocus();
                selectAll();
            }
        }

        Process {
            id: make

            onExited: code => {
                if (code === 0)
                    root.go(root.join(create.name.trim()));
            }
        }
    }

    Mica {
        anchors.fill: parent
    }

    DropArea {
        anchors.fill: parent
        onDropped: drop => {
            if (!drop.hasUrls)
                return;
            const paths = drop.urls.map(u => Paths.toLocalFile(u)).filter(p => p);
            if (!paths.length)
                return;
            drop.accept();
            root.go(paths[0].replace(/\/[^/]+$/, "") || "/");
            root.picked = (root.several ? paths : paths.slice(0, 1)).map(p => p.split("/").pop());
            field.text = root.picked.length === 1 ? root.picked[0] : root.picked.map(n => `"${n}"`).join(" ");
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // --- Título
        Item {
            Layout.fillWidth: true
            implicitHeight: 34

            MouseArea {
                anchors.fill: parent
                onPressed: root.win?.startSystemMove()
            }
            StyledText {
                x: 14
                width: parent.width - 70
                anchors.verticalCenter: parent.verticalCenter
                text: root.win?.title ?? ""
                font: Fluent.font(12)
                elide: Text.ElideRight
            }
            MouseArea {
                anchors.right: parent.right
                width: 46
                height: parent.height
                hoverEnabled: true
                onClicked: root.done([], -1, {})

                Rectangle {
                    anchors.fill: parent
                    color: parent.containsMouse ? "#c42b1c" : "transparent"
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    text: "close"
                    size: 15
                    color: parent.containsMouse ? "#ffffff" : Fluent.text
                }
            }
        }

        // --- Navegación, ruta y búsqueda
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 12
            Layout.bottomMargin: 8
            spacing: 2

            Nav {
                icon: "arrow_back"
                disabled: root.trail.length === 0
                onClicked: root.back()
            }
            Nav {
                icon: "arrow_forward"
                disabled: root.ahead.length === 0
                onClicked: root.forward()
            }
            Nav {
                icon: "arrow_upward"
                disabled: root.dir === "/"
                onClicked: root.up()
            }

            Rectangle {
                id: crumbs

                function edit(): void {
                    address.visible = true;
                    address.text = root.dir;
                    address.forceActiveFocus();
                    address.selectAll();
                }

                Layout.fillWidth: true
                Layout.leftMargin: 6
                implicitHeight: 32
                radius: Fluent.radius
                color: Fluent.control
                border.width: 1
                border.color: Fluent.controlStroke
                clip: true

                MouseArea {
                    anchors.fill: parent
                    onClicked: crumbs.edit()
                }
                Row {
                    id: crumbRow

                    readonly property var parts: {
                        const inHome = root.dir === root.home || root.dir.startsWith(root.home + "/");
                        const rest = (inHome ? root.dir.slice(root.home.length) : root.dir).split("/").filter(p => p);
                        let at = inHome ? root.home : "";
                        return [{ name: inHome ? L10n.t("Inicio") : L10n.t("Sistema"), path: inHome ? root.home : "/" }, ...rest.map(p => ({ name: p, path: at += "/" + p }))];
                    }

                    // Si no cabe, se ve el final, que es donde estás
                    x: Math.min(4, parent.width - width - 4)
                    height: parent.height
                    visible: !address.visible

                    Repeater {
                        model: crumbRow.parts

                        Row {
                            id: crumb

                            required property var modelData
                            required property int index

                            height: crumbRow.height

                            MaterialIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: crumb.index > 0
                                text: "chevron_right"
                                size: 14
                                color: Fluent.text2
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: label.implicitWidth + 14
                                height: 24
                                radius: 4
                                color: spot.containsMouse ? Fluent.hover : "transparent"

                                StyledText {
                                    id: label

                                    anchors.centerIn: parent
                                    text: crumb.modelData.name
                                    font: Fluent.font(13)
                                }
                                MouseArea {
                                    id: spot

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.go(crumb.modelData.path)
                                }
                            }
                        }
                    }
                }
                TextFieldBase {
                    id: address

                    anchors.fill: parent
                    visible: false
                    font: Fluent.font(13)
                    onActiveFocusChanged: {
                        if (!activeFocus)
                            visible = false;
                    }
                    Keys.onReturnPressed: {
                        test.paths = [root.join(text.trim())];
                        visible = false;
                        test.exec(["sh", "-c", '[ -d "$1" ] && echo d || { [ -e "$1" ] && echo f || echo x; }', "_", ...test.paths]);
                    }
                    Keys.onEscapePressed: visible = false
                }
            }

            SearchBar {
                id: search

                Layout.leftMargin: 6
                Layout.preferredWidth: 210
                placeholderText: L10n.t("Buscar en %1").arg(root.dir.split("/").pop() || L10n.t("Sistema"))
                onTextChanged: root.query = text
            }
        }

        // --- Órdenes
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: 6
            spacing: 4

            TextButton {
                type: TextButton.Text
                text: L10n.t("Nueva carpeta")
                onClicked: create.open = true
            }
            TextButton {
                type: TextButton.Text
                text: L10n.t("Abrir en el explorador")
                onClicked: Quickshell.execDetached(["xdg-open", root.dir])
            }
            Item {
                Layout.fillWidth: true
            }
            Nav {
                icon: root.hidden ? "visibility" : "visibility_off"
                onClicked: store.set("hidden", !root.hidden)
            }
            Nav {
                icon: root.big ? "view_list" : "grid_view"
                onClicked: store.set("view", root.big ? "detalles" : "iconos")
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Fluent.divider
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // --- Sitios
            Flickable {
                id: side

                property var marks: []
                property var drives: []
                readonly property var known: [["HOME", L10n.t("Inicio"), "home"], ["DESKTOP", L10n.t("Escritorio"), "desktop_windows"], ["DOWNLOAD", L10n.t("Descargas"), "download"], ["DOCUMENTS", L10n.t("Documentos"), "description"], ["PICTURES", L10n.t("Imágenes"), "image"], ["MUSIC", L10n.t("Música"), "music_note"], ["VIDEOS", L10n.t("Vídeos"), "movie"]]
                property var dirs: ({})
                readonly property var items: {
                    const base = known.map(k => ({ path: k[0] === "HOME" ? root.home : dirs[k[0]] ?? "", name: k[1], icon: k[2] })).filter((p, i, all) => p.path && all.findIndex(q => q.path === p.path) === i);
                    return [...base, ...marks.filter(m => !base.some(b => b.path === m.path)), { gap: true }, ...drives];
                }

                Layout.preferredWidth: 190
                Layout.fillHeight: true
                contentHeight: sideColumn.implicitHeight + 12
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Process {
                    running: true
                    command: ["sh", "-c", "for d in DESKTOP DOWNLOAD DOCUMENTS PICTURES MUSIC VIDEOS; do p=$(xdg-user-dir $d); [ -d \"$p\" ] && printf '%s\\t%s\\n' $d \"$p\"; done"]
                    stdout: StdioCollector {
                        onStreamFinished: side.dirs = text.trim().split("\n").reduce((o, l) => Object.assign(o, { [l.split("\t")[0]]: l.split("\t")[1] }), {})
                    }
                }

                Column {
                    id: sideColumn

                    y: 6
                    width: parent.width

                    Repeater {
                        model: side.items

                        Item {
                            id: place

                            required property var modelData
                            readonly property bool here: root.dir === modelData.path

                            width: sideColumn.width
                            height: modelData.gap ? 13 : 32

                            Rectangle {
                                anchors.centerIn: parent
                                visible: !!place.modelData.gap
                                width: parent.width - 24
                                height: 1
                                color: Fluent.divider
                            }
                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                anchors.topMargin: 1
                                anchors.bottomMargin: 1
                                visible: !place.modelData.gap
                                radius: 4
                                color: place.here || over.containsMouse ? Fluent.hover : "transparent"

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: place.here ? 16 : 0
                                    radius: 1.5
                                    color: Fluent.accent
                                }
                                MaterialIcon {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: place.modelData.icon ?? ""
                                    size: 17
                                    color: Fluent.accent
                                }
                                StyledText {
                                    x: 38
                                    width: parent.width - 44
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: place.modelData.name ?? ""
                                    font: Fluent.font(13)
                                    elide: Text.ElideRight
                                }
                                MouseArea {
                                    id: over

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.go(place.modelData.path)
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillHeight: true
                implicitWidth: 1
                color: Fluent.divider
            }

            // --- Archivos
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.picked = [];
                        root.cursor = -1;
                        root.forceActiveFocus();
                    }
                }
                Loader {
                    id: view

                    anchors.fill: parent
                    sourceComponent: root.big ? iconView : detailView
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 60
                    visible: files.status === FolderListModel.Ready && files.count === 0
                    text: root.query ? L10n.t("Ningún elemento coincide con el criterio de búsqueda.") : L10n.t("Esta carpeta está vacía.")
                    color: Fluent.text2
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Fluent.divider
        }

        // --- Nombre, tipo y botones
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: 14
            columns: 3
            columnSpacing: 10
            rowSpacing: 10

            StyledText {
                text: root.folders ? L10n.t("Carpeta:") : L10n.t("Nombre:")
                font: Fluent.font(13)
            }
            TextFieldBase {
                id: field

                Layout.fillWidth: true
                font: Fluent.font(13)
                placeholderText: root.folders ? root.dir.split("/").pop() : ""
                Keys.onReturnPressed: root.accept()
                Keys.onEnterPressed: root.accept()
                Keys.onEscapePressed: root.done([], -1, {})
            }
            ChoiceBox {
                Layout.preferredWidth: 230
                visible: root.request.filtros.length > 0
                options: root.request.filtros.map((f, i) => ({ text: f.nombre || f.globs.join("; "), value: i }))
                current: root.filter
                onChosen: v => root.filter = v
            }

            RowLayout {
                Layout.columnSpan: 3
                Layout.fillWidth: true
                spacing: 8

                // Lo que añade cada programa, como «Abrir solo para leer»
                Repeater {
                    model: root.request.opciones

                    RowLayout {
                        id: extra

                        required property var modelData

                        spacing: 6

                        StyledSwitch {
                            visible: extra.modelData.valores.length === 0
                            checked: root.choices[extra.modelData.id] === "true"
                            onToggled: root.choices = Object.assign({}, root.choices, { [extra.modelData.id]: String(checked) })
                        }
                        StyledText {
                            text: extra.modelData.texto
                            font: Fluent.font(13)
                        }
                        ChoiceBox {
                            visible: extra.modelData.valores.length > 0
                            options: extra.modelData.valores
                            current: root.choices[extra.modelData.id]
                            onChosen: v => root.choices = Object.assign({}, root.choices, { [extra.modelData.id]: v })
                        }
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                TextButton {
                    Layout.preferredWidth: 120
                    disabled: !root.folders && !field.text.trim()
                    text: root.request.aceptar || (root.saving ? L10n.t("Guardar") : root.folders ? L10n.t("Seleccionar carpeta") : L10n.t("Abrir"))
                    onClicked: root.accept()
                }
                TextButton {
                    Layout.preferredWidth: 120
                    type: TextButton.Tonal
                    text: L10n.t("Cancelar")
                    onClicked: root.done([], -1, {})
                }
            }
        }
    }

    Component {
        id: detailView

        Item {
            function reveal(i: int): void {
                list.positionViewAtIndex(i, ListView.Contain);
            }

            readonly property var cols: [["nombre", L10n.t("Nombre")], ["fecha", L10n.t("Fecha de modificación")], ["tipo", L10n.t("Tipo")], ["size", L10n.t("Tamaño")]]
            readonly property var widths: [Math.max(160, width - 420), 160, 150, 100]

            Row {
                id: header

                x: 8
                height: 28

                Repeater {
                    model: 4

                    MouseArea {
                        id: col

                        required property int index
                        readonly property bool active: (root.prefs.sort ?? "nombre") === cols[index][0]

                        width: widths[index]
                        height: 28
                        hoverEnabled: true
                        onClicked: {
                            if (active)
                                store.set("reversed", !(root.prefs.reversed ?? false));
                            else
                                store.set("sort", cols[index][0]);
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: parent.containsMouse ? Fluent.hover : "transparent"
                        }
                        StyledText {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: cols[col.index][1]
                            color: Fluent.text2
                            font: Fluent.font(12)
                        }
                        MaterialIcon {
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            visible: col.active
                            text: root.prefs.reversed ? "keyboard_arrow_down" : "keyboard_arrow_up"
                            size: 13
                            color: Fluent.text2
                        }
                    }
                }
            }

            ListView {
                id: list

                anchors.fill: parent
                anchors.topMargin: header.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: files
                reuseItems: true

                delegate: Entry {
                    id: line

                    width: ListView.view?.width ?? 0
                    height: 30

                    FileIcon {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 18
                        entry: line
                    }
                    Cell {
                        x: 40
                        width: widths[0] - 40
                        text: line.fileName
                        color: Fluent.text
                    }
                    Cell {
                        x: 16 + widths[0]
                        width: widths[1] - 12
                        text: line.fileModified.toLocaleString(L10n.locale, Locale.ShortFormat)
                    }
                    Cell {
                        x: 16 + widths[0] + widths[1]
                        width: widths[2] - 12
                        text: line.fileIsDir ? L10n.t("Carpeta de archivos") : line.fileSuffix ? L10n.t("Archivo %1").arg(line.fileSuffix.toUpperCase()) : L10n.t("Archivo")
                    }
                    Cell {
                        x: 8 + widths[0] + widths[1] + widths[2]
                        width: widths[3] - 14
                        horizontalAlignment: Text.AlignRight
                        text: line.fileIsDir ? "" : Medidas.bytes(line.fileSize)
                    }
                }
            }
        }
    }

    Component {
        id: iconView

        GridView {
            id: grid

            readonly property int columns: Math.max(1, Math.floor(width / cellWidth))

            function reveal(i: int): void {
                positionViewAtIndex(i, GridView.Contain);
            }

            topMargin: 8
            leftMargin: 8
            cellWidth: 132
            cellHeight: 142
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: files
            reuseItems: true

            delegate: Entry {
                id: tile

                width: grid.cellWidth
                height: grid.cellHeight

                FileIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8
                    implicitSize: 88
                    entry: tile
                }
                StyledText {
                    x: 8
                    y: 100
                    width: parent.width - 16
                    text: tile.fileName
                    font: Fluent.font(12)
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }
    }

    component Nav: IconButton {
        type: IconButton.Text
        iconSize: 17
    }

    component Cell: StyledText {
        anchors.verticalCenter: parent?.verticalCenter
        color: Fluent.text2
        font: Fluent.font(12)
        elide: Text.ElideRight
    }

    component FileIcon: IconImage {
        id: pic

        required property Entry entry
        readonly property bool photo: !entry.fileIsDir && /^(png|jpe?g|webp|gif|bmp|svg|avif)$/i.test(entry.fileSuffix) && entry.fileSize < 40000000

        asynchronous: true
        mipmap: true
        source: photo && implicitSize > 40 ? entry.fileUrl : Quickshell.iconPath(entry.fileIsDir ? "folder" : photo ? "image-x-generic" : /^(mp4|mkv|webm|mov|avi)$/i.test(entry.fileSuffix) ? "video-x-generic" : /^(mp3|flac|ogg|opus|wav|m4a)$/i.test(entry.fileSuffix) ? "audio-x-generic" : /^(zip|7z|rar|tar|gz|xz|zst)$/i.test(entry.fileSuffix) ? "package-x-generic" : /^pdf$/i.test(entry.fileSuffix) ? "application-pdf" : /^(exe|msi)$/i.test(entry.fileSuffix) ? "application-x-executable" : "text-x-generic", "text-x-generic")
    }

    component Entry: Item {
        id: entry

        required property int index
        required property string fileName
        required property string filePath
        required property url fileUrl
        required property date fileModified
        required property double fileSize
        required property bool fileIsDir
        required property string fileSuffix
        readonly property bool chosen: root.picked.includes(fileName)

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            radius: 4
            color: entry.chosen ? Qt.alpha(Fluent.accent, 0.22) : mouse.containsMouse ? Fluent.hover : "transparent"
            border.width: root.cursor === entry.index ? 1 : 0
            border.color: Fluent.strongStroke
        }
        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: event => {
                root.forceActiveFocus();
                root.choose(entry.index, event.modifiers);
            }
            onDoubleClicked: root.openAt(entry.index)
        }
    }
}
