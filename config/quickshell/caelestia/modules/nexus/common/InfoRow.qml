import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Card {
    id: root

    property string value
    property color iconColour: Fluent.text
    property Component leadingComponent
    property bool selectable: true

    inner: false
    implicitHeight: Math.max(subtext ? 64 : 52, valueText.implicitHeight + 24)

    TextEdit {
        id: valueText

        Layout.maximumWidth: root.width * 0.6
        text: root.value
        readOnly: true
        selectByMouse: root.selectable
        color: Fluent.text2
        selectionColor: Fluent.accent
        selectedTextColor: Fluent.onAccent
        font: Fluent.font(14)
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        renderType: Text.NativeRendering
    }
}
