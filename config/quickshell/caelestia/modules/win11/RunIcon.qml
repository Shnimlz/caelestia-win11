import QtQuick

// Icono de Ejecutar: una ventanita que sale disparada
Item {
    id: root

    property real size: 32

    width: size
    height: size

    Rectangle {
        x: root.size * 0.2
        y: root.size * 0.14
        width: root.size * 0.76
        height: root.size * 0.7
        radius: root.size * 0.08
        color: "#f5f5f5"
        border.width: Math.max(1, root.size * 0.03)
        border.color: "#3a7fc1"

        Rectangle {
            width: parent.width
            height: parent.height * 0.26
            radius: parent.radius
            color: "#2f83cf"

            Row {
                anchors.right: parent.right
                anchors.rightMargin: root.size * 0.05
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.size * 0.03

                Repeater {
                    model: 3

                    Rectangle {
                        width: root.size * 0.06
                        height: width
                        color: "#ffffff"
                    }
                }
            }
        }
    }

    Repeater {
        model: [[0.02, 0.44, 0.34], [0.08, 0.58, 0.4], [0, 0.72, 0.28]]

        Rectangle {
            required property var modelData

            x: root.size * modelData[0]
            y: root.size * modelData[1]
            width: root.size * modelData[2]
            height: Math.max(1, root.size * 0.05)
            radius: height / 2
            color: "#5fb0ee"
        }
    }
}
