pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Página: título en 28 px con sus migas y contenido con desplazamiento, de 1000 px como mucho
Item {
    id: root

    required property string title
    required property NexusState nState
    property int depth
    property bool isSubPage: depth > 0
    property int maxWidth: 1000
    property int horizontalPadding: 0
    readonly property int sideMargin: width < 700 ? 20 : 40
    readonly property int cappedWidth: Math.min(maxWidth, width - sideMargin * 2)
    readonly property alias flickable: flickable
    property bool showTitle: true

    // Las páginas de encima (la primera, por número); se fijan al abrir para que no bailen al cerrar
    property var crumbs: []

    // El contenido es la columna; lo demás (datos, temporizadores, diálogos) solo vive aquí
    default property list<QtObject> parts
    readonly property Item contentChild: Array.from(parts).find(p => p instanceof ColumnLayout) ?? null

    Component.onCompleted: {
        // Los diálogos necesitan un sitio en la página para saber en qué ventana están
        for (const p of parts) {
            if (p instanceof Item && p !== contentChild && !p.parent)
                p.parent = root;
        }
        if (depth > 0) {
            const stack = [...nState.subPageIdxStack];
            crumbs = [nState.currentPageIdx, ...stack.slice(0, depth - 1)];
        }
    }

    Flow {
        id: header

        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        width: root.cappedWidth
        spacing: 0
        visible: root.showTitle

        Repeater {
            model: root.crumbs

            Row {
                id: crumb

                required property var modelData
                required property int index

                spacing: 0

                StyledText {
                    text: (crumb.index === 0 ? PageRegistry.pages[crumb.modelData]?.label : PageRegistry.subs[crumb.modelData]) ?? ""
                    font: Fluent.font(28, Font.DemiBold)
                    color: crumbMouse.pressed ? Fluent.text3 : crumbMouse.containsMouse ? Fluent.text : Fluent.text2

                    MouseArea {
                        id: crumbMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.nState.closeTo(crumb.index)
                    }
                }

                MaterialIcon {
                    width: 40
                    height: 37 * Fluent.fontScale
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "chevron_right"
                    size: 20
                    color: Fluent.text2
                }
            }
        }

        StyledText {
            width: Math.min(implicitWidth, root.cappedWidth)
            text: root.title
            font: Fluent.font(28, Font.DemiBold)
            elide: Text.ElideRight
        }
    }

    Flickable {
        id: flickable

        anchors.top: root.showTitle ? header.bottom : parent.top
        anchors.topMargin: root.showTitle ? 12 : 0
        anchors.bottom: parent.bottom
        width: parent.width
        topMargin: 12
        bottomMargin: 32
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: root.contentChild?.implicitHeight ?? 0
        contentItem.children: [root.contentChild]

        TapHandler {
            onTapped: flickable.focus = true
        }
    }

    // Barra de desplazamiento fina que se ensancha al acercarse
    MouseArea {
        id: bar

        readonly property real ratio: flickable.visibleArea.heightRatio
        readonly property bool needed: ratio < 1 && ratio > 0
        readonly property real track: height - 24
        property real grab: -1

        anchors.right: parent.right
        anchors.top: flickable.top
        anchors.bottom: flickable.bottom
        width: 14
        visible: needed
        hoverEnabled: true
        onPressed: e => {
            const top = thumb.y;
            grab = e.y >= top && e.y <= top + thumb.height ? e.y - top : thumb.height / 2;
            drag(e.y);
        }
        onPositionChanged: e => {
            if (pressed)
                drag(e.y);
        }

        function drag(y: real): void {
            const f = Math.max(0, Math.min(1, (y - grab - 12) / (track - thumb.height)));
            const range = flickable.contentHeight + flickable.topMargin + flickable.bottomMargin - flickable.height;
            flickable.contentY = f * range - flickable.topMargin;
        }

        Rectangle {
            id: thumb

            anchors.right: parent.right
            anchors.rightMargin: bar.containsMouse || bar.pressed ? 3 : 4
            y: 12 + bar.track * flickable.visibleArea.yPosition
            width: bar.containsMouse || bar.pressed ? 6 : 2
            height: Math.max(30, bar.track * bar.ratio)
            radius: width / 2
            color: Fluent.strongStroke

            Behavior on width {
                NumberAnimation {
                    duration: Fluent.normal
                }
            }
        }
    }
}
