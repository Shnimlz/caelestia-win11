// Aero Peek: las ventanas se vuelven transparentes y queda su silueta de cristal. Va en la capa
// inferior: como las ventanas reales están a opacidad 0, se ve a través de ellas, y así nunca tapa
// la barra ni las miniaturas.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

StyledWindow {
    id: root

    required property var core
    property bool active: false
    property var target: null
    property var panes: []

    function show(t: var): void {
        root.panes = Hypr.focusedMonitor?.activeWorkspace?.toplevels.values.filter(w => !Hypr.isToplevelIgnored(w)) ?? [];
        root.target = t;
        root.active = true;
        root.core.hideWindows(true);
    }

    function hide(): void {
        if (!root.active)
            return;
        root.active = false;
        root.core.hideWindows(false);
    }

    screen: core.activeScreen
    name: "aero-peek"
    visible: active || layer.opacity > 0.01
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    mask: Region {}

    Item {
        id: layer

        anchors.fill: parent
        opacity: root.active ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Repeater {
            model: root.panes

            Rectangle {
                required property var modelData
                readonly property rect box: root.core.geometry(modelData)

                x: box.x
                y: box.y
                width: box.width
                height: box.height
                radius: 25
                visible: modelData !== root.target
                border.width: 1.5
                border.color: Qt.alpha("white", 0.45)
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.alpha("white", 0.2)
                    }
                    GradientStop {
                        position: 0.45
                        color: Qt.alpha("white", 0.06)
                    }
                    GradientStop {
                        position: 0.46
                        color: Qt.alpha("white", 0.02)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha("white", 0.1)
                    }
                }
            }
        }

        ClippingRectangle {
            readonly property rect box: root.core.geometry(root.target)

            x: box.x
            y: box.y
            width: box.width
            height: box.height
            radius: 25
            color: "transparent"
            visible: root.target !== null

            ScreencopyView {
                anchors.fill: parent
                captureSource: root.active ? root.target?.wayland ?? null : null
                live: true
            }
        }
    }
}
