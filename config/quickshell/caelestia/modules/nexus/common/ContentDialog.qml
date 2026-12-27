pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Cuadro de diálogo de WinUI: oscurece la ventana y pone los botones en una franja abajo
Item {
    id: root

    property bool open
    property string title
    property string message
    property string acceptLabel: L10n.t("Aceptar")
    property string cancelLabel: L10n.t("Cancelar")
    property bool acceptAllowed: true
    property bool accentCancel // cuando lo seguro es cancelar
    property real dialogWidth: 448
    property real contentHeight: -1
    property Component content

    signal accepted
    signal cancelled

    function accept(): void {
        // Primero se avisa: muchos diálogos olvidan lo elegido al cerrarse
        accepted();
        open = false;
    }

    function cancel(): void {
        open = false;
        cancelled();
    }

    visible: false
    onOpenChanged: {
        if (open)
            keys.forceActiveFocus();
    }

    Overlay {
        id: area

        host: root
        z: 90
        visible: opacity > 0
        enabled: root.open
        opacity: root.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Fluent.normal
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.3)
        }

        Item {
            id: keys

            Keys.onEscapePressed: root.cancel()
            Keys.onReturnPressed: {
                // Intro pulsa el botón destacado, que es «Cancelar» cuando la acción no se puede deshacer
                if (root.accentCancel)
                    root.cancel();
                else if (root.acceptAllowed && root.acceptLabel)
                    root.accept();
            }
        }

        RectangularShadow {
            anchors.fill: card
            radius: Fluent.overlayRadius
            blur: 48
            offset.y: 16
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        Rectangle {
            id: card

            anchors.centerIn: parent
            width: Math.min(root.dialogWidth, parent.width - 48)
            height: Math.min(parent.height - 48, column.implicitHeight)
            radius: Fluent.overlayRadius
            color: Fluent.mica
            border.width: 1
            border.color: Fluent.light ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.1)
            clip: true
            scale: root.open ? 1 : 1.05

            Behavior on scale {
                NumberAnimation {
                    duration: Fluent.slow
                    easing.type: Easing.OutCubic
                }
            }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: column

                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 1
                    Layout.bottomMargin: 0
                    implicitHeight: body.implicitHeight + 48
                    color: Fluent.solid
                    topLeftRadius: 7
                    topRightRadius: 7

                    ColumnLayout {
                        id: body

                        anchors.fill: parent
                        anchors.margins: 24
                        spacing: 12

                        StyledText {
                            Layout.fillWidth: true
                            text: root.title
                            font: Fluent.font(20, Font.DemiBold)
                            wrapMode: Text.WordWrap
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: root.message
                            text: root.message
                            wrapMode: Text.WordWrap
                        }

                        Loader {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: root.contentHeight > 0 ? root.contentHeight : item?.implicitHeight ?? 0
                            active: area.visible && root.content
                            visible: active
                            sourceComponent: root.content
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: 24
                    spacing: 8
                    uniformCellSizes: true

                    TextButton {
                        Layout.fillWidth: true
                        visible: root.acceptLabel
                        type: root.accentCancel ? TextButton.Tonal : TextButton.Filled
                        disabled: !root.acceptAllowed
                        text: root.acceptLabel
                        onClicked: root.accept()
                    }

                    TextButton {
                        Layout.fillWidth: true
                        visible: root.cancelLabel
                        type: root.accentCancel ? TextButton.Filled : TextButton.Tonal
                        text: root.cancelLabel
                        onClicked: root.cancel()
                    }
                }
            }
        }
    }
}
