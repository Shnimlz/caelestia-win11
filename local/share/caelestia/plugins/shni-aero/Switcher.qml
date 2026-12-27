// Flip 3D (Win+Tab de Vista/7) y Alt+Tab en cuadrícula. Los dos comparten lista, selección y teclas;
// solo cambia cómo se colocan las tarjetas.
//
// `pos` es un número real sin límites que persigue a `target`. Cada tarjeta deduce su puesto en la
// pila de `índice - pos`, así que girar en cualquier sentido es la misma animación.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.containers
import qs.services
import qs.utils

StyledWindow {
    id: root

    required property var core

    property string mode: "flip"
    property bool open: false
    // Abierto por IPC o ratón: no hay tecla que soltar, se elige con Intro o clic
    property bool sticky: false
    property var wins: []
    property real target: 0
    property real pos: target
    property real t: open ? 1 : 0

    readonly property int count: wins.length
    readonly property int current: count > 0 ? ((Math.round(target) % count) + count) % count : -1
    readonly property var currentWin: current >= 0 ? wins[current] : null

    function step(mode: string, dir: int, sticky = false): void {
        if (root.open) {
            root.target += dir;
            return;
        }
        const list = root.core.windows();
        if (list.length === 0)
            return;
        root.core.unpeek();
        root.mode = mode;
        root.sticky = sticky;
        root.wins = list;
        posAnim.enabled = false;
        root.target = 0;
        posAnim.enabled = true;
        tAnim.type = Anim.DefaultSpatial;
        root.open = true;
        if (mode === "flip" && root.core.settings.flipHidesWindows)
            root.core.hideWindows(true);
        if (list.length > 1)
            root.target = dir;
    }

    function commit(force = false): void {
        if (!root.open || (root.sticky && !force))
            return;
        chosen.win = root.currentWin;
        root.close();
        chosen.restart();
    }

    function cancel(): void {
        if (root.open)
            root.close();
    }

    function close(): void {
        // Antes de cambiar `open`: la animación toma su curva al arrancar
        tAnim.type = Anim.Emphasized;
        root.open = false;
        root.core.hideWindows(false);
    }

    function pick(index: int): void {
        root.target += ((index - root.current + root.count + root.count / 2) % root.count) - root.count / 2;
        root.target = Math.round(root.target);
    }

    screen: core.activeScreen
    name: "aero-switcher"
    visible: open || t > 0.002
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Hyprland ignora un cambio de foco mientras esta capa retiene el teclado: hay que soltarlo antes
    Timer {
        id: chosen

        property var win: null

        interval: 50
        onTriggered: root.core.activate(win)
    }

    Behavior on pos {
        id: posAnim

        Anim {
            type: Anim.DefaultSpatial
        }
    }

    Behavior on t {
        Anim {
            id: tAnim
        }
    }

    Connections {
        function onValuesChanged(): void {
            if (!root.open)
                return;
            const alive = root.wins.filter(w => Hypr.toplevels.values.includes(w));
            if (alive.length === root.wins.length)
                return;
            root.wins = alive;
            if (alive.length === 0)
                root.close();
        }

        target: Hypr.toplevels
    }

    Rectangle {
        anchors.fill: parent
        opacity: Math.min(1, root.t)
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha("black", root.mode === "flip" ? 0.25 : 0.12)
            }
            GradientStop {
                position: 1
                color: Qt.alpha("black", root.mode === "flip" ? 0.6 : 0.12)
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.cancel()
            onWheel: event => root.target += event.angleDelta.y > 0 ? -1 : 1
        }
    }

    FocusScope {
        id: keys

        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            event.accepted = true;
            switch (event.key) {
            case Qt.Key_Tab:
            case Qt.Key_Right:
            case Qt.Key_Down:
                root.target += 1;
                break;
            case Qt.Key_Backtab:
            case Qt.Key_Left:
            case Qt.Key_Up:
                root.target -= 1;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                root.commit(true);
                break;
            case Qt.Key_Escape:
                root.cancel();
                break;
            case Qt.Key_Delete:
                root.currentWin?.wayland?.close();
                break;
            default:
                event.accepted = false;
            }
        }

        Loader {
            anchors.fill: parent
            active: root.visible
            sourceComponent: root.mode === "flip" ? flipView : gridView
        }
    }

    component WindowView: ClippingRectangle {
        id: view

        required property var toplevel
        property bool live: true

        color: Colours.palette.surfaceContainerLow

        IconImage {
            anchors.centerIn: parent
            implicitSize: Math.min(64, parent.height * 0.4)
            visible: !copy.hasContent
            source: Icons.getAppIcon(view.toplevel?.lastIpcObject?.class ?? "", "application-x-executable")
        }

        ScreencopyView {
            id: copy

            anchors.fill: parent
            captureSource: view.toplevel?.wayland ?? null
            live: view.live
        }
    }

    Component {
        id: flipView

        Item {
            id: flip

            Repeater {
                model: root.wins

                Item {
                    id: card

                    required property var modelData
                    required property int index

                    readonly property rect real: root.core.geometry(modelData)
                    readonly property bool onScreen: modelData.workspace === Hypr.focusedMonitor?.activeWorkspace
                    readonly property real fit: Math.min(flip.width * 0.5 / Math.max(1, real.width), flip.height * 0.58 / Math.max(1, real.height), 1)

                    // Puesto en la pila: 0 delante. En (-0.5, 0) sale hacia el espectador y en
                    // (n-1, n-0.5) entra por el fondo; en el empalme es invisible.
                    readonly property real d: {
                        const n = root.count;
                        return ((index - root.pos + 0.5) % n + n) % n - 0.5;
                    }
                    readonly property real shown: d < 0 ? 1 + 2 * d : Math.min(1, Math.max(0, 1 - 2 * (d - root.count + 1)))
                    readonly property real depth: d < 0 ? 1 - d * 0.7 : 1 / (1 + 0.15 * d)

                    readonly property real flipX: flip.width * 0.63 - flip.width * 0.8 * (1 - depth)
                    readonly property real flipY: flip.height * 0.54 - flip.height * 0.52 * (1 - depth)
                    // Las ventanas visibles vuelan desde su sitio real; las demás aparecen en la pila
                    readonly property real k: onScreen ? root.t : 1

                    width: real.width * fit
                    height: real.height * fit
                    x: (1 - k) * (real.x + real.width / 2) + k * flipX - width / 2
                    y: (1 - k) * (real.y + real.height / 2) + k * flipY - height / 2
                    z: 1000 - d * 10
                    scale: (1 - k) / fit + k * depth
                    opacity: shown * (onScreen ? Math.min(1, root.t * 4) : root.t)

                    transform: Rotation {
                        origin.x: card.width / 2
                        origin.y: card.height / 2
                        axis {
                            x: 0
                            y: 1
                            z: 0
                        }
                        angle: 34 * card.k
                    }

                    RectangularShadow {
                        anchors.fill: parent
                        radius: Tokens.rounding.large
                        blur: 40
                        offset.x: -14
                        offset.y: 18
                        color: Qt.alpha("black", 0.5)
                    }

                    WindowView {
                        anchors.fill: parent
                        radius: Tokens.rounding.large
                        toplevel: card.modelData
                        live: card.d < 5
                    }

                    // Canto de cristal
                    Rectangle {
                        anchors.fill: parent
                        radius: Tokens.rounding.large
                        color: "transparent"
                        border.width: 1.5
                        border.color: Qt.alpha("white", card.index === root.current ? 0.55 : 0.22)
                    }

                    // Reflejo diagonal de Aero
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Tokens.rounding.large
                        color: "transparent"

                        Rectangle {
                            width: parent.width * 0.55
                            height: parent.height * 2.2
                            x: parent.width * (0.05 + 0.12 * card.d)
                            y: -parent.height * 0.6
                            rotation: 28
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop {
                                    position: 0
                                    color: "#00ffffff"
                                }
                                GradientStop {
                                    position: 0.7
                                    color: "#16ffffff"
                                }
                                GradientStop {
                                    position: 1
                                    color: "#00ffffff"
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.open
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.pick(card.index);
                            root.commit(true);
                        }
                        onWheel: event => root.target += event.angleDelta.y > 0 ? -1 : 1
                    }
                }
            }

            StyledRect {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 72 + 30 * (1 - root.t)
                opacity: root.t
                radius: Tokens.rounding.full
                color: Qt.alpha(Colours.palette.surfaceContainer, 0.8)
                border.width: 1
                border.color: Qt.alpha("white", 0.12)
                implicitWidth: label.implicitWidth + Tokens.padding.extraLarge * 2
                implicitHeight: label.implicitHeight + Tokens.padding.medium * 2

                Behavior on implicitWidth {
                    Anim {
                        type: Anim.FastSpatial
                    }
                }

                Row {
                    id: label

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.medium

                    IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 24
                        source: Icons.getAppIcon(root.currentWin?.lastIpcObject?.class ?? "", "application-x-executable")
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 620)
                        elide: Text.ElideRight
                        text: root.currentWin?.title ?? ""
                        font: Tokens.font.title.medium
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.core.isMinimized(root.currentWin) ? L10n.t("minimizada") : L10n.t("escritorio %1").arg(root.currentWin?.workspace?.name ?? "")
                        color: Colours.palette.onSurfaceVariant
                        font: Tokens.font.label.medium
                    }
                }
            }
        }
    }

    Component {
        id: gridView

        Item {
            id: grid

            readonly property real gap: 22
            readonly property real header: 34
            readonly property real thumbH: root.count > 12 ? 130 : root.count > 6 ? 165 : 210

            // Filas de miniaturas con su proporción real, centradas
            readonly property var layout: {
                const maxW = grid.width * 0.82;
                const rows = [[]];
                let w = 0;
                for (const win of root.wins) {
                    const g = root.core.geometry(win);
                    const cw = Math.max(150, Math.min(thumbH * 1.9, thumbH * (g.width || 16) / (g.height || 9)));
                    if (w > 0 && w + cw > maxW) {
                        rows.push([]);
                        w = 0;
                    }
                    rows[rows.length - 1].push(cw);
                    w += cw + gap;
                }
                const widths = rows.map(r => r.reduce((a, b) => a + b + gap, -gap));
                const total = Math.max(...widths);
                const cells = [];
                rows.forEach((r, i) => {
                    let x = (total - widths[i]) / 2;
                    for (const cw of r) {
                        cells.push(Qt.rect(x, i * (thumbH + header + gap), cw, thumbH + header));
                        x += cw + gap;
                    }
                });
                return {
                    cells: cells,
                    width: total,
                    height: rows.length * (thumbH + header + gap) - gap
                };
            }

            RectangularShadow {
                anchors.fill: panel
                radius: panel.radius
                scale: panel.scale
                opacity: panel.opacity
                blur: 60
                offset.y: 20
                color: Qt.alpha("black", 0.55)
            }

            StyledRect {
                id: panel

                anchors.centerIn: parent
                width: grid.layout.width + 56
                height: grid.layout.height + 56
                radius: Tokens.rounding.extraLarge
                color: Qt.alpha(Colours.palette.surface, 0.78)
                border.width: 1
                border.color: Qt.alpha("white", 0.1)
                scale: 0.9 + 0.1 * root.t
                opacity: Math.min(1, root.t * 1.5)

                Item {
                    x: 28
                    y: 28

                    // Un solo marco que se desliza de una miniatura a otra
                    Rectangle {
                        readonly property rect cell: grid.layout.cells[root.current] ?? Qt.rect(0, 0, 0, 0)

                        x: cell.x - 9
                        y: cell.y - 7
                        width: cell.width + 18
                        height: cell.height + 16
                        radius: Tokens.rounding.large
                        color: Qt.alpha(Colours.palette.primary, 0.13)
                        border.width: 2.5
                        border.color: Colours.palette.primary

                        Behavior on x {
                            enabled: root.t > 0.5

                            Anim {
                                type: Anim.FastSpatial
                            }
                        }
                        Behavior on y {
                            enabled: root.t > 0.5

                            Anim {
                                type: Anim.FastSpatial
                            }
                        }
                        Behavior on width {
                            enabled: root.t > 0.5

                            Anim {
                                type: Anim.FastSpatial
                            }
                        }
                    }

                    Repeater {
                        model: root.wins

                        Item {
                            id: cell

                            required property var modelData
                            required property int index

                            readonly property rect box: grid.layout.cells[index] ?? Qt.rect(0, 0, 0, 0)
                            readonly property bool minimized: root.core.isMinimized(modelData)

                            x: box.x
                            y: box.y
                            width: box.width
                            height: box.height

                            Row {
                                id: title

                                width: parent.width
                                height: grid.header - 8
                                spacing: Tokens.spacing.small

                                IconImage {
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitSize: 18
                                    source: Icons.getAppIcon(cell.modelData.lastIpcObject?.class ?? "", "application-x-executable")
                                }

                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 18 - parent.spacing
                                    elide: Text.ElideRight
                                    text: cell.modelData.title
                                    font: Tokens.font.label.medium
                                }
                            }

                            WindowView {
                                y: grid.header
                                width: parent.width
                                height: parent.height - grid.header
                                radius: Tokens.rounding.medium
                                toplevel: cell.modelData
                                opacity: cell.minimized ? 0.55 : 1
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                // Solo si el ratón se mueve: al abrirse bajo el cursor no debe robar la selección
                                onPositionChanged: event => {
                                    if (armed.x >= 0 && (Math.abs(event.x - armed.x) + Math.abs(event.y - armed.y)) > 4)
                                        root.pick(cell.index);
                                    else if (armed.x < 0)
                                        armed = Qt.point(event.x, event.y);
                                }
                                onExited: armed = Qt.point(-1, -1)
                                onClicked: event => {
                                    if (event.button === Qt.MiddleButton)
                                        return cell.modelData.wayland?.close();
                                    root.pick(cell.index);
                                    root.commit(true);
                                }

                                property point armed: Qt.point(-1, -1)
                            }
                        }
                    }
                }
            }
        }
    }
}
