import QtQuick
import qs.components.controls as Stock
import qs.modules.nexus.controls

Card {
    id: root

    property alias menuItems: combo.menuItems
    property alias active: combo.active
    property alias fallbackText: combo.fallbackText
    property alias fallbackIcon: combo.fallbackIcon
    property alias menuOnTop: combo.menuOnTop
    property alias comboWidth: combo.minWidth

    signal selected(item: Stock.MenuItem)

    SplitButton {
        id: combo

        disabled: root.disabled
        menu.onItemSelected: item => root.selected(item)
    }
}
