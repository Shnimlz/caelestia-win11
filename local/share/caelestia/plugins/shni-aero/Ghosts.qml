// Capa por la que vuelan las copias de las ventanas al minimizar y restaurar. No recibe ratón ni
// teclado y solo existe mientras hay algo volando.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

StyledWindow {
    id: root

    required property var core
    property int flying: 0
    // Copias de las ventanas minimizadas, por dirección. Se reutilizan al restaurar porque Hyprland
    // redimensiona la ventana real mientras está escondida y una foto nueva saldría deformada.
    property var kept: ({})

    // Vuela una copia de `t` hacia su icono (`out`) o desde él. `ready` hace el cambio real en
    // Hyprland en cuanto la copia ya tapa la ventana, y se llama pase lo que pase.
    function fly(t: var, out: bool, ready: var): void {
        const key = root.core.address(t);
        const old = root.kept[key];
        delete root.kept[key];
        if (old && !out) {
            root.flying++;
            old.icon = root.core.iconPoint(t);
            old.ready = ready;
            old.back();
            return;
        }
        old?.destroy();

        const box = root.core.geometry(t);
        if (box.width <= 0 || (out && t.workspace !== Hypr.focusedMonitor?.activeWorkspace)) {
            ready();
            return;
        }
        root.flying++;
        ghost.createObject(root.contentItem, {
            toplevel: t,
            out: out,
            box: box,
            icon: root.core.iconPoint(t),
            ready: ready
        });
    }

    // Ventanas que se cerraron estando minimizadas
    Connections {
        function onValuesChanged(): void {
            const alive = Hypr.toplevels.values.map(t => root.core.address(t));
            for (const key of Object.keys(root.kept)) {
                if (!alive.includes(key)) {
                    root.kept[key].destroy();
                    delete root.kept[key];
                }
            }
        }

        target: Hypr.toplevels
    }

    screen: core.activeScreen
    name: "aero-ghosts"
    visible: flying > 0
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Component {
        id: ghost

        Item {
            id: g

            property var toplevel
            property bool out
            property rect box
            property point icon
            property var ready
            property bool started: false
            property real t: out ? 0 : 1
            readonly property real speed: g.Tokens.anim.durations.scale

            function start(): void {
                if (started)
                    return;
                started = true;
                failsafe.stop();
                if (out) {
                    ready();
                    leave.start();
                } else {
                    enter.start();
                }
            }

            function back(): void {
                visible = true;
                enter.start();
            }

            anchors.fill: parent

            // Sin imagen (ventana cerrada, captura denegada) se hace el cambio sin animación
            Timer {
                id: failsafe

                interval: 400
                running: true
                onTriggered: {
                    g.started = true;
                    g.ready();
                    g.destroy();
                    root.flying--;
                }
            }

            SequentialAnimation {
                id: leave

                NumberAnimation {
                    target: g
                    property: "t"
                    to: 1
                    duration: 420 * g.speed
                    easing.type: Easing.InOutSine
                }
                ScriptAction {
                    script: {
                        g.visible = false;
                        root.kept[root.core.address(g.toplevel)] = g;
                        root.flying--;
                    }
                }
            }

            SequentialAnimation {
                id: enter

                ParallelAnimation {
                    NumberAnimation {
                        target: g
                        property: "t"
                        to: 0
                        duration: 380 * g.speed
                        easing.type: Easing.OutCubic
                    }
                    // A mitad de vuelo la copia ya casi llegó: el mosaico se abre mientras aterriza
                    SequentialAnimation {
                        PauseAnimation {
                            duration: 200 * g.speed
                        }
                        ScriptAction {
                            script: g.ready()
                        }
                    }
                }
                PauseAnimation {
                    duration: 120
                }
                NumberAnimation {
                    target: g
                    property: "opacity"
                    to: 0
                    duration: 140
                }
                ScriptAction {
                    script: {
                        g.destroy();
                        root.flying--;
                    }
                }
            }

            ScreencopyView {
                id: shot

                width: g.box.width
                height: g.box.height
                captureSource: g.toplevel?.wayland ?? null
                live: false
                onHasContentChanged: {
                    if (hasContent)
                        Qt.callLater(g.start);
                }
            }

            ShaderEffectSource {
                id: tex

                sourceItem: shot
                hideSource: true
                visible: false
                width: shot.width
                height: shot.height
            }

            ShaderEffect {
                property var source: tex
                property real t: g.t
                property real lamp: root.core.settings.lamp ? 1 : 0
                property real radius: 25
                property vector4d src: Qt.vector4d(g.box.x, g.box.y, g.box.width, g.box.height)
                property vector4d dst: Qt.vector4d(g.icon.x, g.icon.y, 16, 0)

                anchors.fill: parent
                visible: shot.hasContent
                mesh: GridMesh {
                    resolution: Qt.size(10, 60)
                }
                vertexShader: Qt.resolvedUrl("shaders/lamp.vert.qsb")
                fragmentShader: Qt.resolvedUrl("shaders/lamp.frag.qsb")
            }
        }
    }
}
