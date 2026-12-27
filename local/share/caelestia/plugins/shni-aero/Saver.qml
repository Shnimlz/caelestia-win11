// Salvapantallas. Cualquier tecla, clic o movimiento lo cierra. No sustituye al bloqueo: cuando
// Caelestia bloquea la sesión, este se retira.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services
import shni.aero

Scope {
    id: root

    required property var core
    property string kind: "pipes"
    property bool active: false
    // Se fija antes de cambiar `active`: la animación toma su duración al arrancar
    property int fade: 900
    readonly property var kinds: ["pipes", "mystify", "stars", "bubbles"]

    function start(name: string): void {
        if (root.active)
            return;
        const others = root.kinds.filter(k => k !== root.kind);
        root.kind = root.kinds.includes(name) ? name : others[Math.floor(Math.random() * others.length)];
        root.fade = 900;
        root.active = true;
    }

    function stop(): void {
        root.fade = 220;
        root.active = false;
    }

    Connections {
        function onSessionLockedChanged(): void {
            if (ShellState.sessionLocked)
                root.stop();
        }

        target: ShellState
    }

    Variants {
        model: Screens.screens

        StyledWindow {
            id: win

            required property ShellScreen modelData
            property point origin: Qt.point(-1, -1)

            screen: modelData
            name: "aero-saver"
            visible: root.active || stage.opacity > 0.01
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            onVisibleChanged: origin = Qt.point(-1, -1)

            Item {
                id: stage

                // Las burbujas necesitan la foto del escritorio antes de taparlo
                readonly property bool ready: root.kind !== "bubbles" || (view.item?.ready ?? false)

                anchors.fill: parent
                focus: true
                opacity: root.active && ready ? 1 : 0
                Keys.onPressed: root.stop()

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.fade
                        easing.type: Easing.InOutQuad
                    }
                }

                Loader {
                    id: view

                    anchors.fill: parent
                    active: win.visible
                    sourceComponent: root.kind === "pipes" ? pipes : root.kind === "bubbles" ? bubbles : shader
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.BlankCursor
                acceptedButtons: Qt.AllButtons
                onPressed: root.stop()
                onWheel: root.stop()
                onPositionChanged: event => {
                    if (win.origin.x < 0)
                        win.origin = Qt.point(event.x, event.y);
                    else if (Math.abs(event.x - win.origin.x) + Math.abs(event.y - win.origin.y) > 12)
                        root.stop();
                }
            }

            Component {
                id: pipes

                Pipes {
                    running: root.active
                }
            }

            Component {
                id: shader

                ShaderEffect {
                    id: scene

                    property real time: 0
                    property real seed: Math.random() * 10
                    property size size: Qt.size(width, height)

                    fragmentShader: Qt.resolvedUrl(`shaders/${root.kind}.frag.qsb`)

                    FrameAnimation {
                        running: win.visible
                        onTriggered: scene.time = elapsedTime
                    }
                }
            }

            Component {
                id: bubbles

                Item {
                    readonly property bool ready: photo.hasContent

                    ScreencopyView {
                        id: photo

                        anchors.fill: parent
                        captureSource: win.modelData
                        live: false
                    }

                    ShaderEffectSource {
                        id: tex

                        sourceItem: photo
                        hideSource: true
                        visible: false
                    }

                    ShaderEffect {
                        id: soap

                        property var source: tex
                        property real time: 0
                        property real seed: Math.random() * 10
                        property size size: Qt.size(width, height)
                        property real dim: 1 - 0.35 * Math.min(1, time / 4)

                        anchors.fill: parent
                        fragmentShader: Qt.resolvedUrl("shaders/bubbles.frag.qsb")

                        FrameAnimation {
                            running: win.visible
                            onTriggered: soap.time = elapsedTime
                        }
                    }
                }
            }
        }
    }
}
