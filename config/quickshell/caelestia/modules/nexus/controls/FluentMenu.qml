pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Caelestia
import qs.services
import qs.components.controls as Stock
import qs.modules.nexus.fluent

// Lista desplegable de WinUI. Se abre sobre el botón, con la opción elegida a su altura.
Item {
    id: root

    required property Item attachTo
    property list<Stock.MenuItem> items
    property Stock.MenuItem active: items[0] ?? null
    property bool expanded
    property bool overlap: true
    property real minWidth: attachTo?.width ?? 0
    readonly property int rowHeight: 36
    readonly property int activeIndex: Math.max(0, Array.from(items).indexOf(active))
    readonly property real fullHeight: items.length * rowHeight + 8

    readonly property real textWidth: Math.max(0, ...Array.from(items).map(i => metrics.advanceWidth(i?.text ?? "") + (i?.icon ? 28 : 0)))

    signal itemSelected(item: Stock.MenuItem)

    visible: false

    FontMetrics {
        id: metrics

        font: Fluent.font(14)
    }

    Overlay {
        id: area

        host: root
        z: 100
        enabled: root.expanded
        visible: root.expanded || card.opacity > 0
        onClicked: root.expanded = false

        TransformWatcher {
            id: watcher

            a: area.parent
            b: root.attachTo
        }

        RectangularShadow {
            anchors.fill: card
            radius: Fluent.overlayRadius
            blur: 24
            offset.y: 8
            opacity: card.opacity
            color: Qt.rgba(0, 0, 0, Fluent.light ? 0.18 : 0.45)
        }

        Rectangle {
            id: card

            readonly property point origin: {
                CUtils.dependency(watcher.transform); // mapToItem no avisa de los cambios
                return root.attachTo && area.parent ? root.attachTo.mapToItem(area.parent, 0, 0) : Qt.point(0, 0);
            }

            width: Math.max(root.minWidth + 8, root.textWidth + 40)
            height: Math.min(root.fullHeight, (area.parent?.height ?? 600) - 24)
            x: Math.max(8, Math.min((area.parent?.width ?? 0) - width - 8, origin.x + root.attachTo.width - width + 4))
            y: {
                const wanted = root.overlap ? origin.y + root.attachTo.height / 2 - root.rowHeight * (root.activeIndex + 0.5) - 4 : origin.y + root.attachTo.height + 4;
                return Math.max(12, Math.min((area.parent?.height ?? 0) - height - 12, wanted));
            }
            radius: Fluent.overlayRadius
            color: Fluent.flyout
            border.width: 1
            border.color: Fluent.flyoutStroke
            opacity: root.expanded ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Fluent.fast
                }
            }

            transform: Scale {
                origin.y: root.overlap ? root.rowHeight * (root.activeIndex + 0.5) + 4 : 0
                yScale: root.expanded ? 1 : 0.6

                Behavior on yScale {
                    enabled: root.expanded

                    NumberAnimation {
                        duration: Fluent.slow
                        easing.type: Easing.OutExpo
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: 4
                contentHeight: root.items.length * root.rowHeight
                clip: contentHeight > height
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    width: parent.width

                    Repeater {
                        model: root.items

                        Item {
                            id: entry

                            required property Stock.MenuItem modelData
                            readonly property bool active: modelData === root?.active

                            width: parent?.width ?? 0
                            height: root.rowHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                anchors.leftMargin: 1
                                anchors.rightMargin: 1
                                radius: Fluent.radius
                                color: entryMouse.pressed ? Fluent.pressed : entryMouse.containsMouse || entry.active ? Fluent.hover : "transparent"
                            }

                            Rectangle {
                                x: 1
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: entry.active ? 16 : 0
                                radius: 1.5
                                color: Fluent.accent
                            }

                            MaterialIcon {
                                id: entryIcon

                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                visible: text
                                text: entry.modelData?.icon ?? ""
                                size: 16
                            }

                            StyledText {
                                x: entryIcon.visible ? 40 : 12
                                width: parent.width - x - 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData?.text ?? ""
                                elide: Text.ElideRight
                            }

                            MouseArea {
                                id: entryMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: root.expanded
                                onClicked: {
                                    const item = entry.modelData;
                                    root.expanded = false;
                                    root.itemSelected(item);
                                    root.active = item;
                                    item.clicked();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
