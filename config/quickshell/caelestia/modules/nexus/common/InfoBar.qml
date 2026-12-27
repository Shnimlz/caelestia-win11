import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Aviso de WinUI: info, success, warning o error, con un botón opcional
Rectangle {
    id: root

    property string severity: "info"
    property string title
    property string message
    property string action
    readonly property color tint: ({
            success: Fluent.success,
            warning: Fluent.caution,
            error: Fluent.critical
        })[severity] ?? Fluent.accent

    signal clicked

    Layout.fillWidth: true
    implicitHeight: Math.max(50, row.implicitHeight + 24)
    radius: Fluent.radius
    color: ({
            success: Fluent.successBack,
            warning: Fluent.cautionBack,
            error: Fluent.criticalBack
        })[severity] ?? Fluent.card
    border.width: 1
    border.color: Fluent.cardStroke

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 16
        spacing: 13

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 16
            implicitHeight: 16
            radius: 8
            color: root.tint

            MaterialIcon {
                anchors.centerIn: parent
                text: ({
                        success: "check",
                        warning: "priority_high",
                        error: "close"
                    })[root.severity] ?? "info_i"
                size: 12
                weight: Font.Bold
                color: Fluent.light ? "#ffffff" : "#000000"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                visible: root.title
                text: root.title
                font: Fluent.font(14, Font.DemiBold)
                wrapMode: Text.WordWrap
            }

            StyledText {
                Layout.fillWidth: true
                visible: root.message
                text: root.message
                wrapMode: Text.WordWrap
            }
        }

        TextButton {
            visible: root.action
            type: TextButton.Tonal
            text: root.action
            onClicked: root.clicked()
        }
    }
}
