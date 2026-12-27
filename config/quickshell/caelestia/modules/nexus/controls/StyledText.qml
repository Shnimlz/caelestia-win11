pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.nexus.fluent

Text {
    id: root

    property bool animate: false

    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    color: Fluent.text
    font: Fluent.font(14)

    Behavior on text {
        enabled: root.animate

        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: 60
            }
            PropertyAction {}
            NumberAnimation {
                target: root
                property: "opacity"
                to: 1
                duration: 120
            }
        }
    }
}
