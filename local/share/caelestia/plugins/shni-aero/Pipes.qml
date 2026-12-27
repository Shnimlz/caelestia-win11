// Tuberías 3D en proyección isométrica. Cada tramo es un rectángulo con degradado de cilindro y el
// eje Z del motor hace de búfer de profundidad: más cerca del espectador, más arriba.
pragma ComponentBehavior: Bound

import QtQuick
import qs.services

Item {
    id: root

    property bool running: true
    readonly property real cell: 46
    readonly property real thick: 21
    readonly property var hues: ["#e4572e", "#29b6a8", "#f3a712", "#4f86f7", "#a8c256", "#c45bd6", "#d9dde2", "#ef6f9a"]

    property var used: ({})
    property var heads: []
    property int pieces: 0
    property int hueOffset: 0

    // Las tres direcciones del espacio y su rumbo en pantalla
    readonly property var axes: [
        { v: [1, 0, 0], angle: 30 },
        { v: [-1, 0, 0], angle: 210 },
        { v: [0, 0, 1], angle: 150 },
        { v: [0, 0, -1], angle: 330 },
        { v: [0, 1, 0], angle: 270 },
        { v: [0, -1, 0], angle: 90 }
    ]

    function project(p: var): point {
        return Qt.point(width / 2 + (p[0] - p[2]) * 0.866 * cell, height / 2 + (p[0] + p[2]) * 0.5 * cell - p[1] * cell);
    }

    // La cámara mira desde (+,+,+)
    function depth(p: var): real {
        return p[0] + p[1] + p[2];
    }

    function inside(p: var): bool {
        const s = project(p);
        return s.x > -cell && s.x < width + cell && s.y > -cell && s.y < height + cell && Math.abs(depth(p)) < 26;
    }

    function free(p: var): bool {
        return !used[p.join()] && inside(p);
    }

    function spawn(i: int): var {
        for (let n = 0; n < 40; n++) {
            const p = [0, 0, 0].map(() => Math.round((Math.random() - 0.5) * 26));
            if (!free(p))
                continue;
            used[p.join()] = true;
            const colour = Qt.color(hues[(hueOffset + i) % hues.length]);
            joint.createObject(field, { at: p, colour: colour, big: true });
            return { p: p, axis: Math.floor(Math.random() * 6), colour: colour };
        }
        return null;
    }

    function reset(): void {
        for (const c of [...field.children])
            c.destroy();
        used = {};
        pieces = 0;
        hueOffset = Math.floor(Math.random() * hues.length);
        heads = [0, 1, 2, 3].map(i => spawn(i));
    }

    function grow(i: int): void {
        const h = heads[i];
        if (!h) {
            heads[i] = spawn(i + Math.floor(Math.random() * hues.length));
            return;
        }
        const next = a => h.p.map((c, k) => c + axes[a].v[k]);
        let options = axes.map((_, a) => a).filter(a => free(next(a)));
        if (options.length === 0) {
            joint.createObject(field, { at: h.p, colour: h.colour, big: true });
            heads[i] = null;
            return;
        }
        const straight = options.includes(h.axis) && Math.random() < 0.72;
        const axis = straight ? h.axis : options[Math.floor(Math.random() * options.length)];
        if (axis !== h.axis)
            joint.createObject(field, { at: h.p, colour: h.colour, big: Math.random() < 0.3 });
        const to = next(axis);
        tube.createObject(field, { from: h.p, to: to, angle: axes[axis].angle, colour: h.colour });
        used[to.join()] = true;
        heads[i] = { p: to, axis: axis, colour: h.colour };
        pieces++;
    }

    onWidthChanged: {
        if (width > 0 && pieces === 0)
            reset();
    }

    Timer {
        interval: 55
        repeat: true
        running: root.running && !wipe.running
        onTriggered: {
            for (let i = 0; i < root.heads.length; i++)
                root.grow(i);
            if (root.pieces > 1100)
                wipe.start();
        }
    }

    SequentialAnimation {
        id: wipe

        PauseAnimation {
            duration: 1200
        }
        NumberAnimation {
            target: field
            property: "opacity"
            to: 0
            duration: 900
        }
        ScriptAction {
            script: {
                root.reset();
                field.opacity = 1;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    Item {
        id: field

        anchors.fill: parent
    }

    Component {
        id: tube

        Item {
            id: seg

            property var from
            property var to
            property real angle
            property color colour
            readonly property point a: root.project(from)

            x: a.x
            y: a.y
            z: (root.depth(from) + root.depth(to)) / 2
            rotation: angle
            transformOrigin: Item.TopLeft

            Rectangle {
                y: -root.thick / 2
                height: root.thick
                // Medio píxel de solape para que no se vea la junta
                width: 0
                antialiasing: true
                // El brillo queda siempre del lado de la luz aunque el tramo esté girado
                rotation: seg.angle > 90 && seg.angle < 270 ? 180 : 0
                transformOrigin: Item.Center
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.darker(seg.colour, 1.7) }
                    GradientStop { position: 0.22; color: seg.colour }
                    GradientStop { position: 0.36; color: Qt.tint(seg.colour, "#a0ffffff") }
                    GradientStop { position: 0.52; color: seg.colour }
                    GradientStop { position: 1; color: Qt.darker(seg.colour, 3.2) }
                }

                NumberAnimation on width {
                    to: root.cell + 0.8
                    duration: 55
                }
            }
        }
    }

    Component {
        id: joint

        Item {
            property var at
            property color colour
            property bool big
            readonly property point c: root.project(at)
            readonly property real d: root.thick * (big ? 1.75 : 1.12)

            x: c.x - d / 2
            y: c.y - d / 2
            z: root.depth(at) + 0.1
            width: d
            height: d

            Image {
                anchors.fill: parent
                source: root.ball(parent.colour)
                smooth: true
            }
        }
    }

    // Una esfera sombreada por color, como SVG para que el motor la reutilice en cada codo
    function ball(c: color): string {
        const hex = x => String(x).slice(-6);
        const stops = [[0, Qt.tint(c, "#d0ffffff")], [0.35, c], [0.75, Qt.darker(c, 1.9)], [1, Qt.darker(c, 3.6)]];
        const svg = `<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64'><defs><radialGradient id='g' cx='.36' cy='.3' r='.72'>${stops.map(s => `<stop offset='${s[0]}' stop-color='%23${hex(s[1])}'/>`).join("")}</radialGradient></defs><circle cx='32' cy='32' r='31.5' fill='url(%23g)'/></svg>`;
        return `data:image/svg+xml;utf8,${svg}`;
    }
}
