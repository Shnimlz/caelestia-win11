pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// SettingsExpander: tarjeta que despliega más filas (usar `Card { inner: true }` dentro)
ConnectedRect {
    id: root

    property alias icon: header.icon
    property alias image: header.image
    property alias label: header.label
    property alias subtext: header.subtext
    property bool open
    property list<Item> trailing
    default property alias rows: body.data

    Layout.fillWidth: true
    implicitHeight: header.implicitHeight + shell.height
    clip: true

    onTrailingChanged: header.trailing.data = trailing
    Component.onCompleted: header.trailing.data = trailing

    Card {
        id: header

        width: parent.width
        clickable: true
        border.width: 0
        color: hovered ? Fluent.hover : "transparent"
        trailingIcon: root.open ? "keyboard_arrow_up" : "keyboard_arrow_down"
        onClicked: root.open = !root.open
    }

    Item {
        id: shell

        y: header.height
        width: parent.width
        height: root.open ? body.implicitHeight : 0
        clip: true
        visible: height > 0

        Behavior on height {
            NumberAnimation {
                duration: Fluent.slow
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            width: parent.width
            height: body.implicitHeight
            color: Fluent.cardInner
        }

        ColumnLayout {
            id: body

            width: parent.width
            spacing: 0
        }
    }

    // Líneas entre filas
    Repeater {
        model: root.open || shell.height > 0 ? body.children.length : 0

        Rectangle {
            required property int index

            visible: body?.children[index]?.visible ?? false
            y: header.height + (body?.children[index]?.y ?? 0)
            width: root.width
            height: 1
            color: Fluent.cardStroke
            opacity: y < root.height ? 1 : 0
        }
    }
}
