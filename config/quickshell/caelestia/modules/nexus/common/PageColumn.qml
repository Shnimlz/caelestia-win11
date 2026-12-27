import QtQuick
import QtQuick.Layouts

// Columna de tarjetas de una página: centrada, separadas 4 px
ColumnLayout {
    required property PageBase page

    anchors.horizontalCenter: parent?.horizontalCenter
    anchors.top: parent?.top
    width: page.cappedWidth
    spacing: 4
}
