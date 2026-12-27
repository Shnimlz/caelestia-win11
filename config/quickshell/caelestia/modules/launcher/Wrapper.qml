pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Caelestia.Config
import qs.components
import qs.modules.launcher.services

// Menú flotante que sale de detrás de la barra, como en Windows 11, en vez de fundirse con el marco
Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property var panels

    readonly property real gap: 12
    readonly property real shadow: 36
    readonly property real cardHeight: content.implicitHeight || 720

    readonly property bool shouldBeActive: screenState.launcher && Config.launcher.enabled
    readonly property real maxHeight: parent.height - gap - shadow

    // 1 escondido detrás de la barra, 0 en su sitio
    property real offsetScale: 1

    onShouldBeActiveChanged: {
        slide.stop();
        slide.to = shouldBeActive ? 0 : 1;
        slide.duration = shouldBeActive ? 330 : 170;
        slide.easing.type = shouldBeActive ? Easing.OutExpo : Easing.InQuad;
        slide.start();
    }

    clip: true
    visible: offsetScale < 1
    implicitWidth: (content.implicitWidth || 640) + shadow * 2
    implicitHeight: cardHeight + gap + shadow

    Component.onCompleted: Qt.callLater(() => Apps) // Carga las apps al arrancar

    NumberAnimation {
        id: slide

        target: root
        property: "offsetScale"
    }

    Item {
        x: root.shadow
        y: root.shadow + (root.cardHeight + root.gap) * root.offsetScale
        width: content.width
        height: root.cardHeight

        RectangularShadow {
            anchors.fill: parent
            radius: 8
            blur: 34
            offset.y: 10
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        Loader {
            id: content

            active: root.shouldBeActive || root.visible
            sourceComponent: Content {
                screenState: root.screenState
                panels: root.panels
                maxHeight: root.maxHeight
            }
        }
    }
}
