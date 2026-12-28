import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.components.containers
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Permiso de administrador cuando no cabe dentro de la ventana que lo pide: oscurece la pantalla, como en Windows
LazyLoader {
    active: Auth.flow !== null && !Auth.embedded

    StyledWindow {
        screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]
        name: "win11-auth"
        anchors.left: true
        anchors.right: true
        anchors.top: true
        anchors.bottom: true
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.5)
        }

        RectangularShadow {
            anchors.fill: card
            radius: Fluent.overlayRadius
            blur: 48
            offset.y: 16
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        Rectangle {
            id: card

            anchors.centerIn: parent
            width: Math.min(480, parent.width - 48)
            height: title.height + prompt.implicitHeight + 60
            radius: Fluent.overlayRadius
            color: Fluent.solid
            border.width: 1
            border.color: Fluent.light ? Qt.rgba(0, 0, 0, 0.2) : Qt.rgba(1, 1, 1, 0.14)

            StyledText {
                id: title

                x: 24
                y: 24
                width: parent.width - 48
                text: L10n.t("¿Permitir cambios en este equipo?")
                font: Fluent.font(20, Font.DemiBold)
                wrapMode: Text.WordWrap
            }

            AuthPrompt {
                id: prompt

                x: 24
                y: title.y + title.height + 12
                width: parent.width - 48
            }
        }
    }
}
