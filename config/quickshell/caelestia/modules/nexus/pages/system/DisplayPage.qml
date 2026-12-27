pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property var monitors: []
    property string chosen
    readonly property var mon: monitors.find(m => m.name === chosen) ?? monitors[0] ?? null
    readonly property var bright: {
        const b = Quickshell.screens.length > 0 && mon ? Brightness.getMonitor(mon.name) : null;
        return b && !isNaN(b.brightness) ? b : null;
    }
    property var previous: null // para deshacer si no confirmas

    readonly property var modes: {
        const out = {};
        for (const m of mon?.availableModes ?? []) {
            const p = m.match(/^(\d+)x(\d+)@([\d.]+)Hz$/);
            if (!p)
                continue;
            const size = `${p[1]}x${p[2]}`;
            if (!out[size])
                out[size] = new Set();
            out[size].add(p[3]);
        }
        const now = mon ? `${mon.width}x${mon.height}` : "";
        if (now && !out[now])
            out[now] = new Set([mon.refreshRate.toFixed(2)]);
        return out;
    }

    function current(): var {
        return { mode: `${mon.width}x${mon.height}@${mon.refreshRate.toFixed(2)}`, position: `${mon.x}x${mon.y}`, scale: mon.scale, transform: mon.transform };
    }

    // Aplica sin guardar; se guarda al confirmar
    function change(patch: var): void {
        const before = current();
        previous = { name: mon.name, value: before };
        const next = Object.assign({}, before, patch);
        HyprSettings.run(HyprSettings.monitorLua(mon.name, next));
        confirm.next = next;
        confirm.seconds = 15;
        confirm.open = true;
        reread.restart();
    }

    title: "Pantalla"

    Component.onCompleted: read.running = true

    Process {
        id: read

        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Timer {
        id: reread

        interval: 700
        onTriggered: read.running = true
    }

    ContentDialog {
        id: confirm

        property var next
        property int seconds

        title: "¿Conservar estos cambios de pantalla?"
        message: `Se volverá a la configuración anterior en ${seconds} segundos.`
        acceptLabel: "Conservar los cambios"
        cancelLabel: "Revertir"
        onAccepted: HyprSettings.set(`monitors`, Object.assign({}, HyprSettings.get("monitors", {}), { [root.previous.name]: next }))
        onCancelled: {
            HyprSettings.run(HyprSettings.monitorLua(root.previous.name, root.previous.value));
            reread.restart();
        }

        Timer {
            running: confirm.open
            interval: 1000
            repeat: true
            onTriggered: {
                if (--confirm.seconds <= 0)
                    confirm.cancel();
            }
        }
    }

    PageColumn {
        page: root

        // Disposición de monitores
        ConnectedRect {
            id: board

            readonly property real minX: Math.min(...root.monitors.map(m => m.x))
            readonly property real minY: Math.min(...root.monitors.map(m => m.y))
            readonly property real spanX: Math.max(...root.monitors.map(m => m.x + m.width / m.scale)) - minX
            readonly property real spanY: Math.max(...root.monitors.map(m => m.y + m.height / m.scale)) - minY
            readonly property real k: Math.min((width - 64) / spanX, 116 / spanY)

            Layout.fillWidth: true
            Layout.bottomMargin: 16
            implicitHeight: 180
            visible: root.monitors.length > 0

            Item {
                anchors.centerIn: parent
                width: board.spanX * board.k
                height: board.spanY * board.k

                Repeater {
                    model: root.monitors

                    Rectangle {
                        id: tile

                        required property var modelData
                        required property int index
                        readonly property bool on: root.mon?.name === modelData.name

                        x: (modelData.x - board.minX) * board.k
                        y: (modelData.y - board.minY) * board.k
                        width: modelData.width / modelData.scale * board.k - 2
                        height: modelData.height / modelData.scale * board.k - 2
                        radius: 4
                        color: on ? Fluent.accent : Fluent.control
                        border.width: 1
                        border.color: Fluent.controlStroke

                        StyledText {
                            anchors.centerIn: parent
                            text: tile.index + 1
                            color: tile.on ? Fluent.onAccent : Fluent.text
                            font: Fluent.font(28, Font.DemiBold)
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.chosen = tile.modelData.name
                        }
                    }
                }
            }
        }

        SectionHeader {
            first: true
            text: "Brillo y color"
        }

        SliderRow {
            icon: "brightness_6"
            label: "Brillo"
            subtext: root.bright ? "Ajusta el brillo del monitor" : "Este monitor no permite cambiar el brillo desde el equipo"
            disabled: !root.bright
            valueLabel: `${Math.round((root.bright?.brightness ?? 0) * 100)} %`
            value: root.bright?.brightness ?? 0
            onMoved: v => root.bright?.setBrightness(v)
        }

        SwitchNavRow {
            icon: "nightlight"
            label: "Luz nocturna"
            subtext: "Usa colores más cálidos para descansar la vista"
            checked: HyprSettings.get("screen.night", false)
            onToggled: v => HyprSettings.set("screen.night", v)
            onClicked: root.nState.openSubPage("pantalla.noche")
        }

        SectionHeader {
            text: "Escala y disposición"
        }

        ChoiceRow {
            icon: "aspect_ratio"
            label: "Escala"
            subtext: "Cambia el tamaño del texto, las aplicaciones y otros elementos"
            options: [1, 1.25, 1.5, 1.75, 2].map(s => ({ text: `${s * 100} %${s === 1 ? " (recomendado)" : ""}`, value: s }))
            current: root.mon?.scale
            fallbackText: root.mon ? `${Math.round(root.mon.scale * 100)} %` : ""
            onChosen: v => root.change({ scale: v })
        }

        ChoiceRow {
            icon: "fit_screen"
            label: "Resolución de pantalla"
            subtext: "Ajusta la resolución al monitor conectado"
            options: Object.keys(root.modes).map((m, i) => ({ text: `${m.replace("x", " × ")}${i === 0 ? " (recomendado)" : ""}`, value: m }))
            current: root.mon ? `${root.mon.width}x${root.mon.height}` : ""
            onChosen: v => root.change({ mode: `${v}@${[...root.modes[v]].sort((a, b) => b - a)[0]}` })
        }

        ChoiceRow {
            icon: "speed"
            label: "Frecuencia de actualización"
            subtext: "Una frecuencia más alta da un movimiento más suave y gasta más energía"
            options: [...(root.modes[root.mon ? `${root.mon.width}x${root.mon.height}` : ""] ?? [])].sort((a, b) => b - a).map(r => ({ text: `${r} Hz`, value: r }))
            current: root.mon?.refreshRate.toFixed(2)
            fallbackText: root.mon ? `${root.mon.refreshRate.toFixed(2)} Hz` : ""
            onChosen: v => root.change({ mode: `${root.mon.width}x${root.mon.height}@${v}` })
        }

        ChoiceRow {
            icon: "screen_rotation"
            label: "Orientación de la pantalla"
            options: [{ text: "Horizontal", value: 0 }, { text: "Vertical", value: 1 }, { text: "Horizontal (volteado)", value: 2 }, { text: "Vertical (volteado)", value: 3 }]
            current: root.mon?.transform
            onChosen: v => root.change({ transform: v })
        }

        SectionHeader {
            text: "Información de la pantalla"
        }

        Expander {
            icon: "monitor"
            label: root.mon ? root.mon.description || root.mon.name : "Pantalla"
            subtext: root.mon ? `Pantalla conectada a ${root.mon.name}` : ""
            open: true

            InfoRow {
                inner: true
                label: "Modo de escritorio"
                value: root.mon ? `${root.mon.width} × ${root.mon.height}, ${root.mon.refreshRate.toFixed(2)} Hz` : ""
            }
            InfoRow {
                inner: true
                label: "Formato de color"
                value: root.mon ? `${root.mon.currentFormat ?? ""} · ${root.mon.colorManagementPreset ?? "srgb"}` : ""
            }
            InfoRow {
                inner: true
                label: "HDR"
                value: root.mon?.hardwareDetails?.hdr ? "Compatible" : "No compatible"
            }
            InfoRow {
                inner: true
                label: "Frecuencia variable (VRR)"
                value: root.mon?.hardwareDetails?.vrrCapable ? root.mon.vrr ? "Activa" : "Compatible, apagada" : "No compatible"
            }
        }
    }
}
