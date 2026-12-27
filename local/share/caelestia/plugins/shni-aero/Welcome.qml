// Pantalla de bienvenida: cuatro luces se juntan, destello, tu foto y nombre, y telón fuera.
// Una vez por sesión de Hyprland; reiniciar el shell no la repite.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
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
    property real gather: 0
    property real flash: 0
    property real aurora: 0
    property real card: 0
    property real curtain: 1

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string marker: `${Quickshell.env("XDG_RUNTIME_DIR")}/hypr/${Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")}/aero-welcome`

    function start(): void {
        if (root.active)
            return;
        root.gather = root.flash = root.aurora = root.card = 0;
        root.curtain = 1;
        root.active = true;
        show.restart();
    }

    function startOncePerSession(): void {
        once.running = true;
    }

    function skip(): void {
        show.stop();
        leave.restart();
    }

    screen: core.activeScreen
    name: "aero-welcome"
    visible: active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: active && curtain === 1 ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // `mkdir` crea la marca y dice si ya existía en un solo paso
    Process {
        id: once

        command: ["mkdir", root.marker]
        onExited: code => {
            if (code === 0)
                root.start();
        }
    }

    SequentialAnimation {
        id: show

        ScriptAction {
            script: root.core.play("welcome")
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "aurora"
                to: 1
                duration: 1800
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "gather"
                to: 1
                duration: 1900
                easing.type: Easing.InOutSine
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: 1750
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: root
                        property: "flash"
                        to: 1
                        duration: 900
                        easing.type: Easing.OutQuad
                    }
                    NumberAnimation {
                        target: root
                        property: "card"
                        to: 1
                        duration: 800
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.1
                    }
                }
            }
        }
        PauseAnimation {
            duration: 1300
        }
        ScriptAction {
            script: leave.start()
        }
    }

    SequentialAnimation {
        id: leave

        NumberAnimation {
            target: root
            property: "curtain"
            to: 0
            duration: 650
            easing.type: Easing.InOutQuad
        }
        ScriptAction {
            script: root.active = false
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.curtain
        scale: 1 + 0.12 * (1 - root.curtain)
        focus: true
        Keys.onPressed: root.skip()

        ShaderEffect {
            id: sky

            property real time: 0
            property real gather: root.gather
            property real flash: root.flash
            property real aurora: root.aurora
            property size size: Qt.size(width, height)

            anchors.fill: parent
            fragmentShader: Qt.resolvedUrl("shaders/welcome.frag.qsb")

            FrameAnimation {
                running: root.active
                onTriggered: sky.time = elapsedTime
            }
        }

        Column {
            x: (parent.width - width) / 2
            y: parent.height * 0.42 - 75
            spacing: 26
            opacity: Math.min(1, root.card * 1.4)

            ClippingRectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: 150
                implicitHeight: 150
                radius: 26
                scale: 0.6 + 0.4 * root.card
                color: Qt.alpha("white", 0.08)
                border.width: 3
                border.color: Qt.alpha("white", 0.55)

                Image {
                    id: face

                    anchors.fill: parent
                    source: `file://${root.home}/.face`
                    sourceSize: Qt.size(300, 300)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                Logo {
                    anchors.centerIn: parent
                    visible: face.status === Image.Error
                    implicitWidth: 90
                    implicitHeight: 64
                    topColour: "white"
                    bottomColour: "white"
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Quickshell.env("USER") ?? ""
                color: "white"
                font.family: Tokens.font.body.medium.family
                font.pixelSize: 38
                font.weight: Font.Light
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: L10n.t("Te damos la bienvenida")
                color: Qt.alpha("white", 0.75)
                font.family: Tokens.font.body.medium.family
                font.pixelSize: 21
                font.weight: Font.Light
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.BlankCursor
            onClicked: root.skip()
        }
    }
}
