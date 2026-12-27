pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.components.controls as Stock

// Lista desplegable a partir de datos: options = [{ text, value, icon? }]
SelectRow {
    id: root

    property var options: []
    property var current

    signal chosen(value: var)

    menuItems: items.instances
    onSelected: item => chosen(item.value)

    Variants {
        id: items

        model: root.options

        Stock.MenuItem {
            required property var modelData

            text: modelData.text
            icon: modelData.icon ?? ""
            value: modelData.value
        }
    }

    Binding {
        target: root
        property: "active"
        value: items.instances.find(i => i.value === root.current) ?? null
    }
}
