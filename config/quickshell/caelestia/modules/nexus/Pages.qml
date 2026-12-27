import QtQuick
import qs.modules.nexus
import qs.modules.nexus.common
import qs.modules.nexus.fluent

// Carga la sección actual. Entra subiendo con un fundido, como en Windows 11.
Item {
    id: root

    required property NexusState nState
    property Item currentItem

    function loadPage(): void {
        currentItem?.destroy();
        currentItem = stack.createObject(container, {
            nState: root.nState
        });
        currentItem.anchors.fill = container;
    }

    clip: true

    Component {
        id: stack

        StackPage {}
    }

    Item {
        id: container

        objectName: "PageContainer"
        width: parent.width
        height: parent.height
        Component.onCompleted: root.loadPage()
    }

    Connections {
        function onNavigated(): void {
            enter.stop();
            root.loadPage();
            enter.start();
        }

        target: root.nState
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: container
            property: "opacity"
            from: 0
            to: 1
            duration: Fluent.normal
        }
        NumberAnimation {
            target: container
            property: "y"
            from: 60
            to: 0
            duration: 300
            easing.type: Easing.OutQuint
        }
    }
}
