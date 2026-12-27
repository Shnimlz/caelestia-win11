pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Tabla del administrador de tareas: columnas que se ordenan, se estiran y se ocultan, grupos plegables y
// celdas coloreadas según el valor. Las filas conservan su sitio en memoria por `key`.
//
// columns: { id, title, width, text(row), heat(row) 0–1, total(), right, icon(row), dim }
//          La primera ocupa lo que sobra y lleva sangría, flecha e icono.
// rows:    { key, header, title, indent, expandable, expanded, icon, glyph, … }
FocusScope {
    id: root

    property var columns: []
    property var rows: []
    property string sortBy: columns[0]?.id ?? ""
    property bool descending
    property var hidden: ({})
    property var widths: ({})
    property var selected: null // key
    property bool tallHeader // totales grandes encima del nombre
    property int firstWidth: 260
    property int rowHeight: 34
    property string empty
    readonly property var shown: columns.filter((c, i) => i === 0 || !hidden[c.id])
    readonly property real othersWidth: shown.slice(1).reduce((a, c) => a + colWidth(c), 0)
    readonly property real nameWidth: Math.max(widths[columns[0]?.id] ?? firstWidth, width - othersWidth - 12)
    readonly property var selectedRow: rows.find(r => r.key === selected) ?? null

    signal sorted(id: string, descending: bool)
    signal toggled(row: var)
    signal activated(row: var)
    signal menuRequested(row: var, item: Item, x: real, y: real)
    signal headerMenu(item: Item, x: real, y: real)
    signal layoutChanged

    function colWidth(c: var): real {
        return widths[c.id] ?? c.width ?? 90;
    }

    function sortWith(id: string): void {
        if (sortBy === id)
            descending = !descending;
        else {
            sortBy = id;
            // Los números empiezan de mayor a menor; los textos, por orden alfabético
            descending = !!columns.find(c => c.id === id)?.right;
        }
        sorted(sortBy, descending);
    }

    function step(d: int): void {
        let i = rows.findIndex(r => r.key === selected);
        do
            i += d;
        while (rows[i]?.header);
        if (!rows[i])
            return;
        selected = rows[i].key;
        list.positionViewAtIndex(i, ListView.Contain);
    }

    function reveal(key: var): void {
        const i = rows.findIndex(r => r.key === key);
        if (i < 0)
            return;
        selected = key;
        list.positionViewAtIndex(i, ListView.Center);
    }

    Keys.onPressed: event => {
        event.accepted = true;
        const row = root.selectedRow;
        switch (event.key) {
        case Qt.Key_Down:
            return root.step(1);
        case Qt.Key_Up:
            return root.step(-1);
        case Qt.Key_PageDown:
            for (let i = 0; i < 10; i++)
                root.step(1);
            return;
        case Qt.Key_PageUp:
            for (let i = 0; i < 10; i++)
                root.step(-1);
            return;
        case Qt.Key_Right:
        case Qt.Key_Left:
            if (row?.expandable && row.expanded !== (event.key === Qt.Key_Right))
                root.toggled(row);
            return;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (row)
                root.activated(row);
            return;
        }
        event.accepted = false;
    }

    Flickable {
        id: wide

        anchors.fill: parent
        contentWidth: Math.max(width, root.nameWidth + root.othersWidth + 12)
        interactive: false
        clip: true

        // --- Cabecera
        Item {
            id: header

            z: 2
            width: wide.contentWidth
            height: root.tallHeader ? 58 : 32

            Row {
                height: parent.height

                Repeater {
                    model: root.shown

                    Item {
                        id: head

                        required property var modelData
                        required property int index
                        readonly property bool active: root.sortBy === modelData.id
                        readonly property bool numeric: !!modelData.right

                        width: index === 0 ? root.nameWidth : root.colWidth(modelData)
                        height: parent.height

                        Rectangle {
                            anchors.fill: parent
                            color: headMouse.pressed ? Fluent.pressed : headMouse.containsMouse ? Fluent.hover : "transparent"
                        }

                        MaterialIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -1
                            visible: head.active
                            text: root.descending ? "keyboard_arrow_down" : "keyboard_arrow_up"
                            size: 13
                            color: Fluent.text2
                        }

                        StyledText {
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            y: 11
                            visible: root.tallHeader && head.modelData.total !== undefined
                            text: head.modelData.total?.() ?? ""
                            font: Fluent.font(18)
                        }

                        StyledText {
                            x: head.index === 0 ? 14 : 10
                            width: parent.width - x - 10
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 7
                            text: head.modelData.title
                            horizontalAlignment: head.numeric ? Text.AlignRight : Text.AlignLeft
                            color: Fluent.text2
                            font: Fluent.font(12)
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: headMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: event => {
                                if (event.button === Qt.RightButton)
                                    root.headerMenu(head, event.x, event.y);
                                else
                                    root.sortWith(head.modelData.id);
                            }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            width: 1
                            height: parent.height
                            color: Fluent.divider
                        }

                        // Estirar la columna; doble clic vuelve al ancho de fábrica
                        MouseArea {
                            property real from
                            property real start

                            anchors.right: parent.right
                            anchors.rightMargin: -4
                            width: 9
                            height: parent.height
                            z: 3
                            cursorShape: Qt.SplitHCursor
                            preventStealing: true
                            onPressed: event => {
                                from = mapToItem(root, event.x, 0).x;
                                start = head.width;
                            }
                            onPositionChanged: event => {
                                const w = Object.assign({}, root.widths);
                                w[head.modelData.id] = Math.max(48, Math.round(start + mapToItem(root, event.x, 0).x - from));
                                root.widths = w;
                            }
                            onReleased: root.layoutChanged()
                            onDoubleClicked: {
                                const w = Object.assign({}, root.widths);
                                delete w[head.modelData.id];
                                root.widths = w;
                                root.layoutChanged();
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Fluent.divider
            }
        }

        // --- Filas
        ListView {
            id: list

            anchors.top: header.bottom
            width: wide.contentWidth
            height: wide.height - header.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cacheBuffer: 200
            reuseItems: true
            interactive: false
            model: ScriptModel {
                objectProp: "key"
                values: root.rows
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    if (event.modifiers & Qt.ShiftModifier)
                        wide.contentX = Math.max(0, Math.min(wide.contentWidth - wide.width, wide.contentX - event.angleDelta.y));
                    else
                        list.contentY = Math.max(list.originY, Math.min(list.originY + Math.max(0, list.contentHeight - list.height), list.contentY - event.angleDelta.y * 0.85));
                }
            }

            delegate: Item {
                id: row

                required property var modelData
                readonly property bool isHeader: !!modelData.header
                readonly property bool chosen: !isHeader && root.selected === modelData.key

                width: list.width
                height: isHeader ? 38 : root.rowHeight

                StyledText {
                    x: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    visible: row.isHeader
                    text: row.modelData.title ?? ""
                    font: Fluent.font(14, Font.DemiBold)
                }

                Row {
                    visible: !row.isHeader
                    height: parent.height

                    Repeater {
                        model: row.isHeader ? [] : root.shown

                        Item {
                            id: cell

                            required property var modelData
                            required property int index
                            readonly property real heat: modelData.heat ? modelData.heat(row.modelData) : -1

                            width: index === 0 ? root.nameWidth : root.colWidth(modelData)
                            height: row.height

                            Rectangle {
                                anchors.fill: parent
                                anchors.rightMargin: 1
                                visible: cell.heat >= 0
                                color: Qt.alpha(Fluent.accent, 0.05 + 0.5 * Math.min(1, Math.sqrt(Math.max(0, cell.heat))))
                            }

                            // Flecha, icono y nombre
                            Loader {
                                active: cell.index === 0
                                anchors.fill: parent
                                sourceComponent: Item {
                                    readonly property real pad: 8 + (row.modelData.indent ?? 0) * 20

                                    MaterialIcon {
                                        x: parent.pad
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !!row.modelData.expandable
                                        text: row.modelData.expanded ? "keyboard_arrow_down" : "chevron_right"
                                        size: 15
                                        color: Fluent.text2

                                    }

                                    IconImage {
                                        id: pic

                                        x: parent.pad + 22
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitSize: 16
                                        visible: !!row.modelData.icon
                                        source: row.modelData.icon ?? ""
                                        asynchronous: true
                                    }

                                    MaterialIcon {
                                        x: parent.pad + 22
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !pic.visible && !!row.modelData.glyph
                                        text: row.modelData.glyph ?? ""
                                        size: 16
                                        color: Fluent.text2
                                    }

                                    StyledText {
                                        x: parent.pad + (pic.visible || row.modelData.glyph ? 46 : 22)
                                        width: parent.width - x - 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: cell.modelData.text(row.modelData)
                                        font: Fluent.font(13)
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MaterialIcon {
                                id: cellIcon

                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: cell.index > 0 && text !== ""
                                text: cell.index > 0 ? cell.modelData.icon?.(row.modelData) ?? "" : ""
                                size: 15
                                color: text === "eco" ? Fluent.success : Fluent.text2
                            }

                            StyledText {
                                visible: cell.index > 0
                                x: cellIcon.visible ? 32 : 10
                                width: parent.width - x - 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: cell.index > 0 ? cell.modelData.text(row.modelData) : ""
                                horizontalAlignment: cell.modelData.right ? Text.AlignRight : Text.AlignLeft
                                color: cell.modelData.dim ? Fluent.text2 : Fluent.text
                                font: Fluent.font(13)
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    visible: !row.isHeader
                    radius: Fluent.radius
                    color: row.chosen ? Qt.alpha(Fluent.text, mouse.containsMouse ? 0.14 : 0.1) : mouse.containsMouse ? Fluent.hover : "transparent"

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 16
                        radius: 1.5
                        visible: row.chosen
                        color: Fluent.accent
                    }
                }

                MouseArea {
                    id: mouse

                    // La flecha tiene su propio clic, debajo de esta zona
                    readonly property real arrowEnd: 30 + (row.modelData.indent ?? 0) * 20

                    anchors.fill: parent
                    enabled: !row.isHeader
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onPressed: event => {
                        root.forceActiveFocus();
                        root.selected = row.modelData.key;
                        if (event.button === Qt.LeftButton && row.modelData.expandable && event.x < arrowEnd)
                            root.toggled(row.modelData);
                    }
                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.menuRequested(row.modelData, row, event.x, event.y);
                    }
                    onDoubleClicked: event => {
                        if (event.button === Qt.LeftButton && event.x >= arrowEnd) {
                            if (row.modelData.expandable)
                                root.toggled(row.modelData);
                            else
                                root.activated(row.modelData);
                        }
                    }
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.rows.length === 0 && root.empty
        text: root.empty
        color: Fluent.text2
    }

    // Barra de desplazamiento: fina, y se ensancha al acercar el ratón
    Item {
        anchors.right: parent.right
        y: header.height
        width: 12
        height: list.height
        visible: list.visibleArea.heightRatio < 1

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 3
            y: list.visibleArea.yPosition * parent.height
            width: bar.containsMouse || bar.pressed ? 6 : 2
            height: Math.max(28, list.visibleArea.heightRatio * parent.height)
            radius: width / 2
            color: Fluent.strongStroke

            Behavior on width {
                NumberAnimation {
                    duration: Fluent.normal
                }
            }
        }

        MouseArea {
            id: bar

            function go(y: real): void {
                const free = list.contentHeight - list.height;
                list.contentY = list.originY + Math.max(0, Math.min(1, (y - 14) / (height - 28))) * free;
            }

            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            onPressed: event => go(event.y)
            onPositionChanged: event => {
                if (pressed)
                    go(event.y);
            }
        }
    }
}
