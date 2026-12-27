import QtQuick

// Icono del Administrador de tareas de Windows 11: una placa azul con su gráfica
Rectangle {
    id: root

    property real size: 16

    width: size
    height: size
    radius: size * 0.2
    gradient: Gradient {
        GradientStop {
            position: 0
            color: "#4cc2f1"
        }
        GradientStop {
            position: 1
            color: "#1673b1"
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.size * 0.2
        spacing: root.size * 0.08

        Repeater {
            model: [0.28, 0.5, 0.38, 0.62]

            Rectangle {
                required property real modelData

                anchors.bottom: parent.bottom
                width: root.size * 0.12
                height: root.size * modelData
                radius: width / 3
                color: "#ffffff"
            }
        }
    }
}
