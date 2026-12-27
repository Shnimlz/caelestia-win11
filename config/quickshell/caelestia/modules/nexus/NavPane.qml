pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.services
import qs.utils
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Panel izquierdo: cuenta, buscador y secciones
Item {
    id: root

    required property NexusState nState

    function focusSearch(): void {
        search.forceActiveFocus();
    }

    Item {
        id: account

        x: 16
        width: parent.width - 32
        height: 76

        StateLayer {
            onClicked: root.nState.open("accounts")
        }

        Avatar {
            id: face

            x: 8
            anchors.verticalCenter: parent.verticalCenter
            size: 60
        }

        Column {
            anchors.left: face.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            StyledText {
                width: parent.width
                text: SysInfo.user
                font: Fluent.font(14, Font.DemiBold)
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                text: L10n.t("Cuenta local")
                font: Fluent.font(12)
                elide: Text.ElideRight
            }
        }
    }

    SearchBar {
        id: search

        anchors.top: account.bottom
        anchors.topMargin: 12
        x: 16
        width: parent.width - 32
        placeholderText: L10n.t("Buscar una configuración")

        property int marked: 0

        onTextChanged: marked = 0
        Keys.onDownPressed: marked = Math.min(results.length - 1, marked + 1)
        Keys.onUpPressed: marked = Math.max(0, marked - 1)
        Keys.onEscapePressed: {
            clear();
            focus = false;
        }
        onAccepted: go(results[marked])

        readonly property var results: PageRegistry.search(text).slice(0, 8)

        function go(hit: var): void {
            if (!hit)
                return;
            clear();
            focus = false;
            root.nState.open(hit.route);
        }
    }

    ListView {
        id: nav

        anchors.top: search.bottom
        anchors.topMargin: 16
        anchors.bottom: parent.bottom
        x: 16
        width: parent.width - 32
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: PageRegistry.pages
        currentIndex: root.nState.currentPageIdx
        highlightFollowsCurrentItem: false

        delegate: Item {
            id: item

            required property var modelData
            required property int index
            readonly property bool current: index === root.nState.currentPageIdx

            width: ListView.view?.width ?? 0
            height: 36

            StateLayer {
                manualHoverOverride: item.current
                onClicked: {
                    if (!item.current || root.nState.subPageIdxStack.length > 0)
                        root.nState.jump(item.index, []);
                }
            }

            Image {
                x: 13
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                sourceSize: Qt.size(36, 36)
                source: Qt.resolvedUrl(`icons/${item.modelData.icon}.svg`)
            }

            StyledText {
                x: 46
                width: parent.width - 54
                anchors.verticalCenter: parent.verticalCenter
                text: item.modelData.label
                elide: Text.ElideRight
            }
        }

        // La raya de énfasis viaja de una sección a otra y se estira por el camino
        Rectangle {
            id: pill

            readonly property real target: root.nState.currentPageIdx * 40 + 10
            property real y1: target
            property real y2: target + 16

            parent: nav.contentItem
            z: 2
            y: Math.min(y1, y2 - 4)
            width: 3
            height: Math.max(4, y2 - y1)
            radius: 1.5
            color: Fluent.accent

            onTargetChanged: {
                const down = target > y1;
                topAnim.duration = down ? 260 : 130;
                bottomAnim.duration = down ? 130 : 260;
            }

            Behavior on y1 {
                NumberAnimation {
                    id: topAnim

                    easing.type: Easing.OutCubic
                }
            }
            Behavior on y2 {
                NumberAnimation {
                    id: bottomAnim

                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    // Resultados
    MouseArea {
        anchors.top: search.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        visible: drop.visible
        hoverEnabled: true
    }

    RectangularShadow {
        anchors.fill: drop
        visible: drop.visible
        radius: 8
        blur: 24
        offset.y: 8
        color: Qt.rgba(0, 0, 0, 0.35)
    }

    Rectangle {
        id: drop

        anchors.top: search.bottom
        anchors.topMargin: 2
        anchors.left: search.left
        anchors.right: search.right
        visible: search.text.trim() !== ""
        height: Math.max(44, hits.implicitHeight + 8)
        radius: 8
        color: Fluent.flyout
        border.width: 1
        border.color: Fluent.flyoutStroke

        StyledText {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            visible: search.results.length === 0
            text: L10n.t("No hay resultados")
            color: Fluent.text2
        }

        Column {
            id: hits

            x: 4
            y: 4
            width: parent.width - 8

            Repeater {
                model: search.results

                Item {
                    id: hit

                    required property var modelData
                    required property int index

                    width: hits.width
                    height: 48

                    StateLayer {
                        anchors.margins: 1
                        manualHoverOverride: search.marked === hit.index
                        onEntered: search.marked = hit.index
                        onClicked: search.go(hit.modelData)
                    }

                    Image {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        sourceSize: Qt.size(36, 36)
                        source: Qt.resolvedUrl(`icons/${hit.modelData.icon}.svg`)
                    }

                    Column {
                        x: 42
                        width: parent.width - 50
                        anchors.verticalCenter: parent.verticalCenter

                        StyledText {
                            width: parent.width
                            text: hit.modelData.title
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width
                            text: hit.modelData.path
                            color: Fluent.text2
                            font: Fluent.font(12)
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
