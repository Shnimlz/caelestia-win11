pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.nexus.fluent

// Superficie de un menú de Windows 11 con submenús, marcas, letras de acceso y teclado.
// entries: { text, icon, run, sub: [...], checked, radio, enabled, hint } o { separator: true }
// Un `&` en `text` subraya la letra siguiente, que activa la entrada: «Administrador de &tareas».
Item {
    id: root

    property var entries: []
    property bool open
    property bool accelerators // subrayar las letras (menús abiertos con el teclado)
    property real minWidth: 160
    property int rowHeight: 32
    property Item bounds: parent // los submenús no se salen de aquí
    property MenuPanel parentMenu: null
    property int current: -1
    property int openSub: -1
    readonly property bool hasIcons: entries.some(e => e.icon)
    readonly property bool hasChecks: entries.some(e => e.checked !== undefined)
    readonly property int textX: 12 + (hasChecks ? 24 : 0) + (hasIcons ? 28 : 0)
    readonly property real wanted: Math.max(minWidth, ...entries.map(e => e.separator ? 0 : textX + metrics.advanceWidth(plain(e.text)) + (e.hint ? 32 + metrics.advanceWidth(e.hint) : 0) + (e.sub ? 44 : 24)))
    readonly property alias surface: card

    signal closed // eligió algo o pulsó Esc

    function plain(text: string): string {
        return (text ?? "").replace("&", "");
    }

    function rich(text: string): string {
        const safe = (text ?? "").replace(/</g, "&lt;");
        return accelerators ? safe.replace(/&(?!lt;)(.)/, "<u>$1</u>") : safe.replace(/&(?!lt;)/, "");
    }

    function usable(i: int): bool {
        const e = entries[i];
        return !!e && !e.separator && e.enabled !== false;
    }

    function trigger(i: int): void {
        const e = entries[i];
        if (!usable(i))
            return;
        if (e.sub) {
            openSub = i;
            return;
        }
        let top = root;
        while (top.parentMenu)
            top = top.parentMenu;
        top.closed();
        e.run?.();
    }

    function step(d: int): void {
        let i = current;
        for (let k = 0; k < entries.length; k++) {
            i = (i + d + entries.length) % entries.length;
            if (usable(i)) {
                current = i;
                return;
            }
        }
    }

    // Devuelve true si la tecla era para el menú
    function key(event: var): bool {
        const sub = openSub >= 0 ? subLoader.item : null;
        if (sub && sub.current >= 0 && sub.key(event))
            return true;
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Tab:
            step(1);
            return true;
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            if (current < 0)
                current = 0;
            step(-1);
            return true;
        case Qt.Key_Right:
            if (entries[current]?.sub) {
                openSub = current;
                Qt.callLater(() => subLoader.item?.step(1));
            }
            return true;
        case Qt.Key_Left:
            if (parentMenu) {
                current = -1;
                parentMenu.openSub = -1;
            }
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            if (current >= 0) {
                const hasSub = !!entries[current].sub;
                trigger(current);
                if (hasSub)
                    Qt.callLater(() => subLoader.item?.step(1));
            }
            return true;
        case Qt.Key_Escape:
            if (parentMenu) {
                current = -1;
                parentMenu.openSub = -1;
            } else {
                closed();
            }
            return true;
        }
        const letter = event.text.toLowerCase();
        if (!letter || event.modifiers & (Qt.ControlModifier | Qt.AltModifier))
            return false;
        const i = entries.findIndex((e, k) => usable(k) && (e.text.match(/&(.)/)?.[1] ?? "").toLowerCase() === letter);
        if (i < 0)
            return false;
        current = i;
        const hasSub = !!entries[i].sub;
        trigger(i);
        if (hasSub)
            Qt.callLater(() => subLoader.item?.step(1));
        return true;
    }

    width: Math.ceil(wanted) + 10
    height: column.implicitHeight + 8
    visible: open || card.opacity > 0
    onOpenChanged: {
        openSub = -1;
        if (open)
            current = -1;
    }

    FontMetrics {
        id: metrics

        font: Fluent.font(14)
    }

    RectangularShadow {
        anchors.fill: card
        radius: Fluent.overlayRadius
        blur: 24
        offset.y: 8
        opacity: card.opacity
        color: Qt.rgba(0, 0, 0, Fluent.light ? 0.18 : 0.45)
    }

    Rectangle {
        id: card

        anchors.fill: parent
        radius: Fluent.overlayRadius
        color: Fluent.flyout
        border.width: 1
        border.color: Fluent.flyoutStroke
        opacity: root.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Fluent.fast
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: column

            x: 4
            y: 4
            width: parent.width - 8

            Repeater {
                model: root.entries

                Item {
                    id: entry

                    required property var modelData
                    required property int index
                    readonly property bool usable: !modelData.separator && modelData.enabled !== false
                    readonly property color ink: usable ? Fluent.text : Fluent.textDisabled

                    width: column.width
                    height: modelData.separator ? 7 : root.rowHeight

                    Rectangle {
                        visible: !!entry.modelData.separator
                        x: -4
                        y: 3
                        width: parent.width + 8
                        height: 1
                        color: Fluent.divider
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        visible: entry.usable
                        radius: Fluent.radius
                        color: mouse.pressed ? Fluent.pressed : root.current === entry.index || root.openSub === entry.index ? Fluent.hover : "transparent"
                    }

                    MaterialIcon {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!entry.modelData.checked
                        text: entry.modelData.radio ? "fiber_manual_record" : "check"
                        size: entry.modelData.radio ? 9 : 15
                        fill: 1
                        color: entry.ink
                    }

                    MaterialIcon {
                        x: 11 + (root.hasChecks ? 24 : 0)
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!entry.modelData.icon
                        text: entry.modelData.icon ?? ""
                        size: 16
                        color: entry.ink
                    }

                    Text {
                        x: root.textX
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.StyledText
                        renderType: Text.NativeRendering
                        text: entry.modelData.text ? root.rich(entry.modelData.text) : ""
                        color: entry.ink
                        font: Fluent.font(14)
                    }

                    StyledText {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!entry.modelData.hint
                        text: entry.modelData.hint ?? ""
                        color: Fluent.text2
                        font: Fluent.font(12)
                    }

                    MaterialIcon {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!entry.modelData.sub
                        text: "chevron_right"
                        size: 15
                        color: entry.usable ? Fluent.text2 : Fluent.textDisabled
                    }

                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onContainsMouseChanged: {
                            if (!containsMouse)
                                return;
                            root.current = entry.usable ? entry.index : -1;
                            hover.restart();
                        }
                        onClicked: root.trigger(entry.index)
                    }
                }
            }
        }
    }

    // Los submenús se abren al dejar quieto el ratón, como en Windows
    Timer {
        id: hover

        interval: 220
        onTriggered: root.openSub = root.entries[root.current]?.sub ? root.current : -1
    }

    Loader {
        id: subLoader

        readonly property Item rowItem: root.openSub >= 0 ? column.children[root.openSub] ?? null : null

        active: root.openSub >= 0 && root.open
        source: active ? "MenuPanel.qml" : ""
        z: 1
        onLoaded: {
            item.parentMenu = root;
            item.bounds = Qt.binding(() => root.bounds);
            item.accelerators = Qt.binding(() => root.accelerators);
            item.rowHeight = root.rowHeight;
            item.entries = Qt.binding(() => root.entries[root.openSub]?.sub ?? []);
            const at = root.mapToItem(root.bounds, 0, 0);
            const y = rowItem?.y ?? 0;
            item.x = Qt.binding(() => at.x + root.width - 4 + item.width > root.bounds.width - 8 && at.x - item.width > 0 ? 4 - item.width : root.width - 4);
            item.y = Qt.binding(() => Math.min(y, root.bounds.height - 8 - item.height - at.y));
            item.open = true;
        }
    }
}
