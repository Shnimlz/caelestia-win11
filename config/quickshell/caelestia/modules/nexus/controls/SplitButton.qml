import QtQuick
import qs.components.controls as Stock
import qs.modules.nexus.fluent

// ComboBox de WinUI con la interfaz del SplitButton de Caelestia
Rectangle {
    id: root

    enum Type {
        Filled,
        Tonal
    }

    property int type: SplitButton.Tonal
    property bool disabled
    property bool menuOnTop
    property string fallbackIcon
    property string fallbackText
    property real minLeftWidth
    property real minWidth: 120
    property real maxWidth: 320

    property alias menuItems: menu.items
    property alias active: menu.active
    property alias expanded: menu.expanded
    readonly property alias menu: menu
    readonly property alias label: label
    readonly property alias stateLayer: stateLayer

    implicitWidth: Math.min(maxWidth, Math.max(minWidth, Math.ceil(measure.width) + 52))
    implicitHeight: Fluent.controlHeight
    radius: Fluent.radius
    color: disabled ? Fluent.controlDisabled : stateLayer.pressed || expanded ? Fluent.controlPressed : stateLayer.containsMouse ? Fluent.controlHover : Fluent.control
    border.width: 1
    border.color: Fluent.controlStroke

    Behavior on color {
        ColorAnimation {
            duration: Fluent.fast
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        x: 3
        width: parent.width - 6
        height: 1
        color: Fluent.controlEdge
        opacity: 0.8
    }

    TextMetrics {
        id: measure

        font: label.font
        text: label.text
    }

    StyledText {
        id: label

        anchors.left: parent.left
        anchors.right: chevron.left
        anchors.leftMargin: 11
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.active?.activeText ?? root.fallbackText
        color: root.disabled ? Fluent.textDisabled : Fluent.text
        elide: Text.ElideRight
    }

    MaterialIcon {
        id: chevron

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: stateLayer.pressed ? 2 : 0
        text: "keyboard_arrow_down"
        size: 16
        color: root.disabled ? Fluent.textDisabled : Fluent.text2

        Behavior on anchors.verticalCenterOffset {
            NumberAnimation {
                duration: Fluent.fast
            }
        }
    }

    StateLayer {
        id: stateLayer

        disabled: root.disabled
        showHoverBackground: false
        onClicked: {
            if (root.menuItems.length > 0)
                root.expanded = true;
        }
    }

    FluentMenu {
        id: menu

        attachTo: root
    }
}
