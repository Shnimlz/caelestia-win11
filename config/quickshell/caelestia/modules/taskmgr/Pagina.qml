import QtQuick
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Marco de una página: título y botones arriba, contenido debajo
Item {
    id: root

    property string title
    property string query
    property alias tools: tools.data
    default property alias body: body.data

    Item {
        id: head

        width: parent.width
        height: 50

        StyledText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            font: Fluent.font(14, Font.DemiBold)
        }

        Row {
            id: tools

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Fluent.divider
        }
    }

    Item {
        id: body

        anchors.top: head.bottom
        anchors.bottom: parent.bottom
        width: parent.width
    }
}
