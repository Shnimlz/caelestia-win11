import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components

StyledRect {
    id: root

    required property ScreenState screenState

    implicitWidth: 36
    implicitHeight: 36
    radius: Tokens.rounding.small
    color: stateLayer.containsMouse ? Qt.alpha(Colours.palette.error, 0.14) : "transparent"

    Behavior on color {
        CAnim {}
    }

    StateLayer {
        id: stateLayer

        anchors.fill: parent
        radius: Tokens.rounding.small
        onClicked: root.screenState.session = !root.screenState.session
    }

    MaterialIcon {
        id: icon

        anchors.centerIn: parent
        text: "power_settings_new"
        color: Colours.palette.error
        fontStyle: Tokens.font.icon.builders.small.weight(Font.Bold).build()
        scale: stateLayer.pressed ? 0.88 : (stateLayer.containsMouse ? 1.08 : 1.0)

        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }
    }
}
