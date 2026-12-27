import QtQuick
import qs.modules.nexus.fluent

// Gráfica del administrador de tareas: cuadrícula que avanza con el tiempo, relleno y línea de 1 px
Item {
    id: root

    property var values: []
    property var values2: null // segunda serie, a trazos (envío, escritura, kernel)
    property real max: 100
    property int points: 60
    property int tick // cambia con cada muestra: mueve la cuadrícula
    property color colour: Fluent.accent
    property bool grid: true
    property bool frame: true
    property int columns: 10
    property int rows: 10

    onValuesChanged: canvas.requestPaint()
    onValues2Changed: canvas.requestPaint()
    onMaxChanged: canvas.requestPaint()
    onColourChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(root.colour, 0.04)
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        onPaint: {
            const c = getContext("2d");
            const w = width;
            const h = height;
            c.reset();
            const n = root.points;
            const step = w / (n - 1);
            if (root.grid) {
                c.strokeStyle = Qt.alpha(root.colour, 0.22);
                c.lineWidth = 1;
                c.beginPath();
                const gap = w / root.columns;
                const shift = (root.tick * step) % gap;
                for (let x = w - shift; x > 0; x -= gap) {
                    c.moveTo(Math.round(x) + 0.5, 0);
                    c.lineTo(Math.round(x) + 0.5, h);
                }
                for (let i = 1; i < root.rows; i++) {
                    const y = Math.round(h * i / root.rows) + 0.5;
                    c.moveTo(0, y);
                    c.lineTo(w, y);
                }
                c.stroke();
            }
            const y = v => h - 0.5 - Math.max(0, Math.min(1, v / (root.max || 1))) * (h - 1);
            const trace = (vals, fill, dash) => {
                const m = vals.length;
                if (m < 2)
                    return;
                const x0 = w - (m - 1) * step;
                c.beginPath();
                c.moveTo(x0, y(vals[0]));
                for (let i = 1; i < m; i++)
                    c.lineTo(x0 + i * step, y(vals[i]));
                c.strokeStyle = root.colour;
                c.lineWidth = 1.2;
                c.setLineDash(dash ? [4, 3] : []);
                c.stroke();
                if (fill) {
                    c.lineTo(w, h);
                    c.lineTo(x0, h);
                    c.closePath();
                    c.fillStyle = Qt.alpha(root.colour, 0.2);
                    c.fill();
                }
            };
            trace(root.values, true, false);
            if (root.values2)
                trace(root.values2, false, true);
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.frame
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(root.colour, 0.75)
    }
}
