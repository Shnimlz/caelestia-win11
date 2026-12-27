pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

DialogRowButton {
    id: root

    required property var model
    property var selectedItem

    function keyFor(item: var): string {
        return item.id;
    }

    function labelFor(item: var): string {
        return item.label;
    }

    onOpenChanged: {
        if (open)
            selectedItem = null;
    }

    acceptAllowed: !!selectedItem

    content: Component {
        ListView {
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.model

            delegate: Item {
                id: item

                required property var modelData
                readonly property bool selected: root.selectedItem === root.keyFor(modelData)

                width: ListView.view?.width ?? 0
                height: 40

                StateLayer {
                    anchors.margins: 2
                    manualHoverOverride: item.selected
                    onClicked: root.selectedItem = root.keyFor(item.modelData)
                    onDoubleClicked: {
                        root.open = false;
                        root.accepted();
                    }
                }

                Rectangle {
                    x: 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: item.selected ? 16 : 0
                    radius: 1.5
                    color: Fluent.accent
                }

                StyledText {
                    x: 14
                    width: parent.width - 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.labelFor(item.modelData)
                    elide: Text.ElideRight
                }
            }
        }
    }
}
