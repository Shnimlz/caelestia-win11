import QtQuick

Card {
    id: root

    property string text
    readonly property QtObject iconLabel: QtObject {
        property real fill
    }
    readonly property QtObject subLabel: QtObject {
        property bool animate
    }

    label: text
    clickable: true
    chevron: trailingIcon !== ""
    trailingIcon: ""
}
