// Panel de emojis de Windows (Win+.): cuadrícula por categorías, nombre al pasar el ratón y copia al
// hacer clic. Mayús + clic lo deja abierto y va juntando varios.
//
// El contenido es una lista de filas (título o hasta `columns` piezas), así que solo existen en
// memoria las filas que se ven aunque haya casi dos mil emojis.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components.containers
import qs.services
import qs.utils
import qs.modules.launcher

StyledWindow {
    id: root

    required property var core

    readonly property string dir: Qt.resolvedUrl("datos").toString().replace(/^file:\/\//, "")
    readonly property string toneMark: "\ue000"
    readonly property var tones: ["", "\u{1F3FB}", "\u{1F3FC}", "\u{1F3FD}", "\u{1F3FE}", "\u{1F3FF}"]
    readonly property var tabs: [
        { icon: "😀", name: "Emojis" },
        { icon: ";-)", name: "Kaomojis" },
        { icon: "Ω", name: L10n.t("Símbolos") }
    ]

    property bool open
    property real t: open ? 1 : 0
    property int tab
    property int tone
    property bool tonePicker
    property var recent: []
    property var groups: []
    property var others: ({})
    property string query
    property string picked
    property int selRow: -1
    property int selCol
    property var hovered: null

    readonly property int cell: 44
    readonly property int columns: tab === 1 ? 2 : 8
    readonly property string search: plain(query.trim())
    // Los datos traen el nombre en español y en inglés; los demás idiomas usan el inglés
    readonly property bool spanish: L10n.language === "es"

    // Filas: { title } o { items }. `group` marca dónde empieza cada categoría
    readonly property var rows: {
        const out = [];
        const add = (title, items, group) => {
            if (items.length === 0)
                return;
            out.push({ title: title, group: group });
            for (let i = 0; i < items.length; i += columns)
                out.push({ items: items.slice(i, i + columns), group: group });
        };
        const source = tab === 0 ? groups.map(g => ({ nombre: g.nombre, en: g.en, items: g.emojis })) : (tab === 1 ? others.kaomojis : others.simbolos) ?? [];
        if (search) {
            const words = search.split(/\s+/);
            const found = [];
            for (const g of source)
                for (const e of g.items) {
                    const name = plain(nameOf(e));
                    const all = `${name} ${plain(`${e[1]} ${e[2] ?? ""}`)}`;
                    if (!words.every(w => all.includes(w)))
                        continue;
                    // Primero lo que empieza por lo escrito, luego el nombre, luego las palabras clave
                    const rank = name.startsWith(search) ? 0 : words.every(w => name.split(/[\s:,-]+/).some(n => n.startsWith(w))) ? 1 : words.every(w => ` ${all}`.includes(` ${w}`)) ? 2 : 3;
                    found.push({ e: e, rank: rank, i: found.length });
                }
            found.sort((a, b) => a.rank - b.rank || a.i - b.i);
            add(L10n.t("Resultados"), found.map(f => f.e), -2);
            return out;
        }
        if (tab === 0)
            add(L10n.t("Usados recientemente"), recent, -1);
        source.forEach((g, i) => add(spanish ? g.nombre : g.en, g.items, i));
        return out;
    }
    readonly property int currentGroup: rows[Math.max(0, list.indexAt(10, list.contentY + 40))]?.group ?? -1

    function plain(s: string): string {
        return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    function nameOf(item: var): string {
        return (!spanish && (item[4] ?? (tab > 0 && item[2]))) || item[1];
    }

    function show(item: var): string {
        return tone > 0 && item[3] ? item[3].split(toneMark).join(tones[tone]) : item[0];
    }

    function toggle(): void {
        if (open)
            return close();
        others = others.simbolos ? others : JSON.parse(otherFile.text());
        groups = groups.length > 0 ? groups : JSON.parse(emojiFile.text());
        query = "";
        input.text = "";
        picked = "";
        tonePicker = false;
        tab = 0;
        select(-1, 0);
        list.positionViewAtBeginning();
        open = true;
        input.forceActiveFocus();
    }

    function close(): void {
        open = false;
        hovered = null;
    }

    function setTab(i: int): void {
        tab = i;
        tonePicker = false;
        select(-1, 0);
        list.positionViewAtBeginning();
    }

    function goTo(group: int): void {
        input.text = "";
        select(-1, 0);
        const i = rows.findIndex(r => r.title && r.group === group);
        list.positionViewAtIndex(Math.max(0, i), ListView.Beginning);
    }

    function choose(item: var, keep: bool): void {
        const text = show(item);
        picked = keep ? picked + text : text;
        Quickshell.execDetached(["wl-copy", "--", picked]);
        // Se guarda al cerrar: si la fila de recientes creciera ahora, todo saltaría bajo el ratón
        if (tab === 0)
            used.unshift(item);
        if (!keep)
            close();
    }

    property var used: []

    function saveRecent(): void {
        if (used.length === 0)
            return;
        const all = [...used, ...recent];
        recent = all.filter((e, i) => all.findIndex(o => o[0] === e[0]) === i).slice(0, 24);
        used = [];
        save();
    }

    function save(): void {
        stateFile.setText(JSON.stringify({ tono: tone, recientes: recent }));
    }

    function select(row: int, col: int): void {
        selRow = row;
        selCol = col;
        if (row >= 0)
            list.positionViewAtIndex(row, ListView.Contain);
    }

    // Flechas: salta los títulos y se ajusta a filas más cortas
    function move(dx: int, dy: int): void {
        if (rows.length === 0)
            return;
        if (selRow < 0)
            return select(1, 0);
        let row = selRow;
        let col = selCol + dx;
        const step = dy || (col < 0 ? -1 : col >= (rows[row].items?.length ?? 0) ? 1 : 0);
        if (step !== 0) {
            do
                row += step;
            while (rows[row]?.title);
            if (!rows[row])
                return;
            if (!dy)
                col = step > 0 ? 0 : rows[row].items.length - 1;
        }
        select(row, Math.min(col, rows[row].items.length - 1));
    }

    onSearchChanged: {
        select(search && rows.length > 1 ? 1 : -1, 0);
        list.positionViewAtBeginning();
    }

    screen: core.activeScreen
    name: "aero-emoji"
    visible: open || t > 0.002
    onVisibleChanged: {
        if (!visible)
            saveRecent();
    }
    anchors.bottom: true
    // Sitio de sobra alrededor para la sombra y el nombre del emoji
    implicitWidth: panel.width + 80
    implicitHeight: panel.height + 100
    margins.bottom: 34
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region {
        item: panel
    }

    Behavior on t {
        NumberAnimation {
            duration: root.open ? 220 : 110
            easing.type: root.open ? Easing.OutCubic : Easing.InCubic
        }
    }

    HyprlandFocusGrab {
        active: root.open
        windows: [root]
        onCleared: root.close()
    }

    FileView {
        id: emojiFile

        path: `${root.dir}/emojis.json`
        blockLoading: true
    }

    FileView {
        id: otherFile

        path: `${root.dir}/otros.json`
        blockLoading: true
    }

    FileView {
        id: stateFile

        path: `${Paths.state}/aero-emojis.json`
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const s = JSON.parse(text());
                root.tone = Math.max(0, Math.min(5, s.tono ?? 0));
                root.recent = (s.recientes ?? []).filter(e => Array.isArray(e) && e[0]);
            } catch (e) {
                console.warn("Aero: no se pudo leer la lista de emojis recientes");
            }
        }
    }

    RectangularShadow {
        anchors.fill: panel
        radius: panel.radius
        opacity: panel.opacity
        blur: 32
        offset.y: 8
        color: Qt.alpha("black", 0.4)
    }

    Rectangle {
        id: panel

        anchors.horizontalCenter: parent.horizontalCenter
        y: 60 + 24 * (1 - root.t)
        width: root.cell * 8 + 32
        height: 428
        radius: 8
        opacity: root.t
        color: Win11.background
        border.width: 1
        border.color: Win11.outline

        // Pestañas
        Row {
            id: tabRow

            x: 12
            y: 8
            spacing: 4

            Repeater {
                model: root.tabs

                Tile {
                    id: tabTile

                    required property var modelData
                    required property int index

                    width: 44
                    height: 34
                    tip: modelData.name
                    glyph: modelData.icon
                    glyphSize: index === 0 ? 18 : 15
                    onClicked: root.setTab(index)

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: 16
                        height: 3
                        radius: 1.5
                        visible: root.tab === tabTile.index
                        color: Win11.accent
                    }
                }
            }
        }

        Tile {
            id: closeTile

            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 8
            width: 34
            height: 34
            tip: L10n.t("Cerrar")
            glyph: "✕"
            glyphSize: 13
            onClicked: root.close()
        }

        Tile {
            anchors.right: closeTile.left
            anchors.rightMargin: 4
            y: 8
            width: 34
            height: 34
            visible: root.tab === 0
            tip: L10n.t("Tono de piel")
            glyph: `✋${root.tones[root.tone]}`
            glyphSize: 17
            onClicked: root.tonePicker = !root.tonePicker
        }

        // Buscador
        Rectangle {
            id: field

            x: 16
            y: 50
            width: parent.width - 32
            height: 34
            radius: 4
            color: Win11.field
            border.width: 1
            border.color: Win11.divider

            Rectangle {
                anchors.bottom: parent.bottom
                x: 1
                width: parent.width - 2
                height: 2
                radius: 1
                color: Win11.accent
            }

            TextInput {
                id: input

                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                focus: true
                clip: true
                color: Win11.text
                selectionColor: Win11.accent
                font: Win11.font(14)
                onTextChanged: root.query = text

                Keys.onPressed: event => {
                    event.accepted = true;
                    switch (event.key) {
                    case Qt.Key_Right:
                        root.move(1, 0);
                        break;
                    case Qt.Key_Left:
                        root.move(-1, 0);
                        break;
                    case Qt.Key_Down:
                        root.move(0, 1);
                        break;
                    case Qt.Key_Up:
                        root.move(0, -1);
                        break;
                    case Qt.Key_Tab:
                        root.setTab((root.tab + 1) % 3);
                        break;
                    case Qt.Key_Backtab:
                        root.setTab((root.tab + 2) % 3);
                        break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                        const item = root.rows[root.selRow]?.items?.[root.selCol];
                        if (item)
                            root.choose(item, event.modifiers & Qt.ShiftModifier);
                        break;
                    case Qt.Key_Escape:
                        if (input.text)
                            input.text = "";
                        else
                            root.close();
                        break;
                    default:
                        event.accepted = false;
                    }
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: !input.text
                    text: root.tab === 0 ? L10n.t("Buscar emojis") : root.tab === 1 ? L10n.t("Buscar kaomojis") : L10n.t("Buscar símbolos")
                    color: Win11.text2
                    font: Win11.font(14)
                }
            }
        }

        ListView {
            id: list

            x: 16
            y: 92
            width: parent.width - 32
            height: (footer.visible ? footer.y : panel.height - 8) - y
            clip: true
            model: root.rows
            boundsBehavior: Flickable.StopAtBounds
            cacheBuffer: 200
            onMovementStarted: root.hovered = null

            delegate: Item {
                id: row

                required property var modelData
                required property int index

                width: list.width
                height: modelData.title ? 34 : root.cell

                Text {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Boolean(row.modelData.title)
                    text: row.modelData.title ?? ""
                    color: Win11.text
                    font: Win11.font(13, Font.DemiBold)
                }

                Row {
                    Repeater {
                        model: row.modelData.items ?? []

                        Tile {
                            required property var modelData
                            required property int index

                            width: list.width / root.columns
                            height: root.cell
                            tip: root.nameOf(modelData)
                            glyph: root.show(modelData)
                            glyphSize: root.tab === 0 ? 25 : root.tab === 1 ? 14 : 19
                            emoji: root.tab === 0
                            selected: root.selRow === row.index && root.selCol === index
                            onClicked: keep => root.choose(modelData, keep)
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.search && root.rows.length === 0
                text: L10n.t("No hay resultados")
                color: Win11.text2
                font: Win11.font(14)
            }
        }

        // Barra de desplazamiento fina
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 5
            y: list.y + list.visibleArea.yPosition * list.height
            width: 3
            height: Math.max(24, list.visibleArea.heightRatio * list.height)
            radius: 1.5
            visible: list.visibleArea.heightRatio < 1
            color: Win11.text3
        }

        // Categorías
        Rectangle {
            id: footer

            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            x: 1
            width: parent.width - 2
            height: 44
            bottomLeftRadius: 7
            bottomRightRadius: 7
            visible: root.tab === 0
            color: Win11.footer

            Row {
                anchors.centerIn: parent

                Repeater {
                    model: [{ icono: "🕒", nombre: L10n.t("Usados recientemente"), group: -1 }, ...root.groups.map((g, i) => ({ icono: g.icono, nombre: root.spanish ? g.nombre : g.en, group: i }))]

                    Tile {
                        id: groupTile

                        required property var modelData

                        width: 37
                        height: 36
                        tip: modelData.nombre
                        glyph: modelData.icono
                        glyphSize: 17
                        emoji: true
                        visible: modelData.group >= 0 || root.recent.length > 0
                        opacity: root.currentGroup === modelData.group || hovering ? 1 : 0.6
                        onClicked: root.goTo(modelData.group)

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            width: 16
                            height: 3
                            radius: 1.5
                            visible: root.currentGroup === groupTile.modelData.group
                            color: Win11.accent
                        }
                    }
                }
            }
        }

        // Lo que se lleva juntado con Mayús + clic
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 52
            visible: root.open && root.picked !== ""
            width: Math.min(panel.width - 40, copied.implicitWidth + 24)
            height: 32
            radius: 16
            color: Win11.menu
            border.width: 1
            border.color: Win11.outline

            Text {
                id: copied

                anchors.centerIn: parent
                width: Math.min(implicitWidth, panel.width - 64)
                elide: Text.ElideLeft
                text: L10n.t("Copiado: %1").arg(root.picked)
                color: Win11.text
                font: Win11.font(13)
            }
        }

        // Tonos de piel
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 46
            visible: root.tonePicker
            width: toneRow.width + 8
            height: 44
            radius: 8
            color: Win11.menu
            border.width: 1
            border.color: Win11.outline

            Row {
                id: toneRow

                x: 4
                y: 4

                Repeater {
                    model: [L10n.t("Sin tono"), L10n.t("Claro"), L10n.t("Medio claro"), L10n.t("Medio"), L10n.t("Medio oscuro"), L10n.t("Oscuro")]

                    Tile {
                        required property string modelData
                        required property int index

                        width: 36
                        height: 36
                        tip: modelData
                        glyph: `✋${root.tones[index]}`
                        glyphSize: 20
                        emoji: true
                        selected: root.tone === index
                        onClicked: {
                            root.tone = index;
                            root.tonePicker = false;
                            root.save();
                        }
                    }
                }
            }
        }
    }

    // Nombre de lo que hay bajo el ratón
    Timer {
        id: tipDelay

        interval: 350
        running: root.hovered !== null
    }

    Rectangle {
        readonly property point at: {
            root.hovered; // mapToItem no avisa de los cambios
            return root.hovered?.mapToItem(null, root.hovered.width / 2, 0) ?? Qt.point(0, 0);
        }

        visible: root.open && root.hovered !== null && !tipDelay.running
        x: Math.max(4, Math.min(root.width - width - 4, at.x - width / 2))
        y: at.y - height - 4
        width: tipText.implicitWidth + 18
        height: 28
        radius: 4
        color: Win11.menu
        border.width: 1
        border.color: Win11.outline

        Text {
            id: tipText

            anchors.centerIn: parent
            text: root.hovered?.tip ?? ""
            color: Win11.text
            font: Win11.font(12)
        }
    }

    component Tile: Rectangle {
        id: tile

        property string tip
        property string glyph
        property int glyphSize: 20
        property bool emoji
        property bool selected
        readonly property alias hovering: mouse.containsMouse

        signal clicked(keep: bool)

        radius: 4
        color: mouse.pressed ? Win11.pressed : mouse.containsMouse || selected ? Win11.hover : "transparent"
        border.width: selected ? 2 : 0
        border.color: Win11.accent
        Component.onDestruction: {
            if (root.hovered === tile)
                root.hovered = null;
        }

        Text {
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 4)
            elide: Text.ElideRight
            text: tile.glyph
            color: Win11.text
            font.family: tile.emoji ? "Noto Color Emoji" : Win11.family
            font.pixelSize: tile.glyphSize
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            onContainsMouseChanged: {
                if (containsMouse)
                    root.hovered = tile;
                else if (root.hovered === tile)
                    root.hovered = null;
            }
            onClicked: event => tile.clicked(Boolean(event.modifiers & Qt.ShiftModifier))
        }
    }
}
