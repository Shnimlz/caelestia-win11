pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.launcher

// Menú desplegable de Windows 11. `entries`: { icon, text, run } o { separator: true }
Item {
    id: root

    property var entries: []
    property bool open: false
    property bool upwards: false
    property real menuWidth: 200

    width: menuWidth
    height: column.implicitHeight + 8
    visible: open || card.opacity > 0

    RectangularShadow {
        anchors.fill: card
        radius: 8
        blur: 18
        offset.y: 6
        opacity: card.opacity
        color: Qt.rgba(0, 0, 0, 0.4)
    }

    Rectangle {
        id: card

        anchors.fill: parent
        radius: 8
        color: Win11.menu
        border.width: 1
        border.color: Win11.outline
        opacity: root.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 83
            }
        }

        transform: Translate {
            y: root.open ? 0 : root.upwards ? 24 : -24

            Behavior on y {
                enabled: root.open

                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutExpo
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: column

            x: 4
            y: 4
            width: parent.width - 8

            Repeater {
                model: root.entries

                Item {
                    id: entry

                    required property var modelData

                    width: column.width
                    height: modelData.separator ? 7 : 34

                    Rectangle {
                        visible: entry.modelData.separator ?? false
                        x: -4
                        y: 3
                        width: parent.width + 8
                        height: 1
                        color: Win11.divider
                    }

                    Win11Surface {
                        anchors.fill: parent
                        anchors.topMargin: 1
                        anchors.bottomMargin: 1
                        visible: !entry.modelData.separator
                        onClicked: {
                            root.open = false;
                            entry.modelData.run();
                        }

                        Win11Icon {
                            x: 11
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.icon ?? ""
                            size: 17
                        }

                        Text {
                            x: 40
                            width: parent.width - 48
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.text ?? ""
                            color: Win11.text
                            font: Win11.font(13)
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
