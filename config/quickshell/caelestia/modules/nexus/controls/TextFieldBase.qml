import QtQuick
import QtQuick.Templates
import qs.modules.nexus.fluent

// Campo de texto de WinUI: 32 px y raya de énfasis abajo al escribir
TextField {
    id: root

    property bool isError
    property bool frame: true

    implicitWidth: Math.max(120, contentWidth + leftPadding + rightPadding)
    implicitHeight: Fluent.controlHeight
    leftPadding: 11
    rightPadding: 11
    topPadding: 0
    bottomPadding: 0

    color: enabled ? Fluent.text : Fluent.textDisabled
    placeholderTextColor: Fluent.text2
    selectionColor: Fluent.accent
    selectedTextColor: Fluent.onAccent
    font: Fluent.font(14)
    renderType: echoMode === TextField.Password ? TextField.QtRendering : TextField.NativeRendering
    verticalAlignment: TextInput.AlignVCenter
    selectByMouse: true
    hoverEnabled: true

    background: Rectangle {
        visible: root.frame
        radius: Fluent.radius
        color: !root.enabled ? Fluent.controlDisabled : root.activeFocus ? Fluent.controlFocused : root.hovered ? Fluent.controlHover : Fluent.control
        border.width: 1
        border.color: Fluent.controlStroke

        Behavior on color {
            ColorAnimation {
                duration: Fluent.fast
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: root.activeFocus || root.isError ? 2 : 1
            clip: true

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 10
                radius: Fluent.radius
                color: root.isError ? Fluent.critical : root.activeFocus ? Fluent.accent : Fluent.strongStroke
            }
        }
    }

    StyledText {
        x: root.leftPadding
        width: parent.width - root.leftPadding - root.rightPadding
        y: (parent.height - root.bottomPadding - height) / 2
        visible: !root.text && !root.preeditText
        text: root.placeholderText
        color: root.placeholderTextColor
        font: root.font
        elide: Text.ElideRight
    }
}
