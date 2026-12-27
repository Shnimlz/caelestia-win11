import QtQuick
import QtQuick.Layouts

// Fila que abre un cuadro de diálogo
RowButton {
    id: root

    required property Item rootParent
    required property string header
    required property Component content
    required property string acceptLabel
    property bool acceptAllowed: true
    property bool separateContent
    property int horizontalContentMargin
    property real openWidth: 448
    property real openHeight: 460
    property bool open

    signal accepted
    signal cancelled

    text: label
    trailingIcon: "chevron_right"
    onClicked: open = true

    ContentDialog {
        id: dialog

        open: root.open
        title: root.header
        content: root.content
        contentHeight: root.openHeight - 160
        dialogWidth: root.openWidth
        acceptLabel: root.acceptLabel
        acceptAllowed: root.acceptAllowed
        onAccepted: {
            root.open = false;
            root.accepted();
        }
        onCancelled: {
            root.open = false;
            root.cancelled();
        }
    }

    onOpenChanged: dialog.open = open
}
