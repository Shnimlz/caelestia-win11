import QtQuick
import qs.modules.nexus.fluent

// Botón de WinUI. Filled = énfasis, Tonal = estándar, Text = sutil.
Rectangle {
    id: root

    enum ButtonType {
        Filled,
        Tonal,
        Text
    }

    property bool checked
    property bool disabled
    property bool isToggle
    property bool isRound
    property bool radiusMorph
    property bool shapeMorph
    property bool fillWidth

    property font font: Fluent.font(14)
    property int type: ButtonBase.Filled

    property real padding: 0
    property real horizontalPadding: 11
    property real verticalPadding: 5

    readonly property alias pressed: stateLayer.pressed
    readonly property alias hovered: stateLayer.containsMouse
    readonly property alias stateLayer: stateLayer

    property color activeColour: Fluent.accent
    property color inactiveColour
    property color activeOnColour: Fluent.onAccent
    property color inactiveOnColour: Fluent.text
    property color disabledColour: Fluent.controlDisabled
    property color disabledOnColour: Fluent.textDisabled

    property bool internalChecked
    property real shapeMorphExpansion: 0
    readonly property bool accented: isToggle ? internalChecked : type === ButtonBase.Filled
    readonly property color onColour: disabled ? disabledOnColour : accented ? activeOnColour : pressed ? Fluent.text2 : inactiveOnColour

    property real pressedRadius: 4
    property real checkedRadius: 4
    property real defaultRadius: 4

    signal clicked

    onCheckedChanged: internalChecked = checked
    Component.onCompleted: internalChecked = checked

    required implicitWidth
    required implicitHeight

    radius: Fluent.radius
    color: {
        if (type === ButtonBase.Text && !accented)
            return disabled ? "transparent" : pressed ? Fluent.pressed : hovered ? Fluent.hover : "transparent";
        if (disabled)
            return accented ? Fluent.accentDisabled : Fluent.controlDisabled;
        if (accented)
            return pressed ? Fluent.accentPressed : hovered ? Fluent.accentHover : Fluent.accent;
        return pressed ? Fluent.controlPressed : hovered ? Fluent.controlHover : Fluent.control;
    }
    border.width: type === ButtonBase.Text && !accented ? 0 : 1
    border.color: accented ? Qt.rgba(1, 1, 1, 0.08) : Fluent.controlStroke

    Behavior on color {
        ColorAnimation {
            duration: Fluent.fast
        }
    }

    // El borde de abajo un poco más marcado da el relieve de los botones de Windows 11
    Rectangle {
        visible: root.border.width > 0 && !root.disabled && !root.pressed
        anchors.bottom: parent.bottom
        x: 3
        width: parent.width - 6
        height: 1
        color: root.accented ? Qt.rgba(0, 0, 0, 0.14) : Fluent.controlEdge
        opacity: 0.8
    }

    StateLayer {
        id: stateLayer

        disabled: root.disabled
        showHoverBackground: false
        onClicked: {
            if (root.isToggle)
                root.internalChecked = !root.internalChecked;
            root.clicked();
        }
    }
}
