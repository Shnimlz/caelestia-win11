pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.components.controls as Stock

// ComboBox suelto a partir de datos: options = [{ text, value, icon? }]
SplitButton {
    id: root

    property var options: []
    property var current

    signal chosen(value: var)

    menuItems: items.instances
    menu.onItemSelected: item => chosen(item.value)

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
