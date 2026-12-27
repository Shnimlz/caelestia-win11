import QtQuick
import qs.modules.nexus.controls

Card {
    id: root

    property real value
    property real from: 0
    property real to: 99
    property real stepSize: 1

    signal moved(value: real)

    StyledSpinBox {
        id: box

        from: root.from
        to: root.to
        stepSize: root.stepSize
        onValueModified: root.moved(value)

        Binding {
            target: box
            property: "value"
            value: root.value
        }
    }
}
