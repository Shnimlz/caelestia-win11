import QtQuick
import qs.modules.nexus.fluent

// Menú contextual dentro de una ventana: `popup(item, x, y, entries)`
Item {
    id: root

    readonly property alias open: panel.open

    function popup(from: Item, x: real, y: real, entries: var): void {
        panel.entries = entries;
        const p = from.mapToItem(area.parent, x, y);
        panel.x = Math.max(4, p.x + panel.width > area.parent.width - 4 ? p.x - panel.width : p.x);
        panel.y = Math.max(4, Math.min(p.y, area.parent.height - panel.height - 4));
        panel.open = true;
        keys.forceActiveFocus();
    }

    function close(): void {
        panel.open = false;
        root.closed();
    }

    signal closed

    visible: false

    Overlay {
        id: area

        host: root
        z: 110
        acceptedButtons: Qt.AllButtons
        enabled: panel.open
        visible: panel.open || panel.surface.opacity > 0
        onPressed: root.close()

        Item {
            id: keys

            Keys.onPressed: event => event.accepted = panel.key(event)
        }

        MenuPanel {
            id: panel

            bounds: area
            onClosed: root.close()
        }
    }
}
