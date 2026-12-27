pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services

// Miniaturas vivas de una app de la barra. Dejar el ratón sobre una enseña esa ventana en su sitio
// (Aero Peek, si el plugin Aero está activo); clic la abre, clic central la cierra.
Item {
    id: root

    required property PopoutState popouts
    required property var bar

    readonly property var windows: (bar?.taskbarContextItem?.windows ?? []).filter(w => Hypr.toplevels.values.includes(w))
    readonly property real thumbHeight: windows.length > 4 ? 100 : 140

    function close(): void {
        Hooks.call("aero.unpeek");
        root.popouts.hasCurrent = false;
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    onWindowsChanged: {
        if (windows.length === 0)
            close();
    }
    Component.onDestruction: {
        Hooks.call("aero.unpeek");
        if (bar)
            bar.previewHovered = false;
    }

    HoverHandler {
        margin: root.Tokens.padding.large
        onHoveredChanged: {
            if (root.bar)
                root.bar.previewHovered = hovered;
            if (!hovered)
                Hooks.call("aero.unpeek");
        }
    }

    Row {
        id: row

        spacing: Tokens.spacing.small

        Repeater {
            model: root.windows

            StyledRect {
                id: thumb

                required property var modelData

                readonly property var box: modelData.lastIpcObject?.size ?? [16, 9]
                readonly property real viewWidth: Math.max(120, Math.min(root.thumbHeight * 1.9, root.thumbHeight * box[0] / Math.max(1, box[1])))
                readonly property bool minimized: Hooks.call("aero.isMinimized", [modelData]) === true

                implicitWidth: viewWidth + 16
                implicitHeight: root.thumbHeight + 44
                radius: Tokens.rounding.medium
                color: area.containsMouse || closeArea.containsMouse ? Qt.alpha(Colours.palette.onSurface, 0.1) : "transparent"

                Behavior on color {
                    CAnim {}
                }

                Timer {
                    interval: 450
                    running: area.containsMouse
                    onTriggered: Hooks.call("aero.peek", [thumb.modelData])
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: event => {
                        if (event.button === Qt.MiddleButton) {
                            thumb.modelData.wayland?.close();
                            return;
                        }
                        root.close();
                        if (Hooks.hasFunction("aero.activate"))
                            Hooks.call("aero.activate", [thumb.modelData]);
                        else
                            thumb.modelData.wayland?.activate();
                    }
                }

                StyledText {
                    x: 10
                    y: 7
                    width: parent.width - 20 - closeBtn.width
                    text: thumb.modelData.title ?? ""
                    font: Tokens.font.label.medium
                    elide: Text.ElideRight
                }

                StyledRect {
                    id: closeBtn

                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 5
                    implicitWidth: 22
                    implicitHeight: 22
                    radius: Tokens.rounding.small
                    opacity: area.containsMouse || closeArea.containsMouse ? 1 : 0
                    color: closeArea.containsMouse ? Colours.palette.error : "transparent"

                    Behavior on opacity {
                        Anim {
                            type: Anim.FastEffects
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "close"
                        color: closeArea.containsMouse ? Colours.palette.onError : Colours.palette.onSurface
                        fontStyle: Tokens.font.icon.small
                    }

                    MouseArea {
                        id: closeArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: thumb.modelData.wayland?.close()
                    }
                }

                ClippingRectangle {
                    x: 8
                    y: 34
                    width: thumb.viewWidth
                    height: root.thumbHeight
                    radius: Tokens.rounding.small
                    color: Colours.palette.surfaceContainerLowest
                    opacity: thumb.minimized ? 0.6 : 1

                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: thumb.modelData.wayland ?? null
                        live: true
                    }
                }
            }
        }
    }
}
