import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.fluent

// Texto de un registro o unas diferencias, que se puede seleccionar. Con `diff`, colorea lo que entra y sale.
Rectangle {
    id: root

    property string text
    property bool diff
    property real maxHeight: 280
    property real indent: 0

    function paint(line: string): string {
        const s = line.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/ /g, "&nbsp;") || "&nbsp;";
        const c = line[0] === "+" ? Fluent.success : line[0] === "-" ? Fluent.critical : line.startsWith("@@") ? Fluent.accent : null;
        return c ? `<font color="${c}">${s}</font>` : s;
    }

    Layout.fillWidth: true
    Layout.leftMargin: indent
    Layout.rightMargin: indent ? 16 : 0
    Layout.bottomMargin: indent ? 14 : 0
    implicitHeight: Math.min(maxHeight, body.implicitHeight + 20)
    radius: Fluent.radius
    color: Fluent.light ? Qt.rgba(0, 0, 0, 0.04) : Qt.rgba(0, 0, 0, 0.3)

    Flickable {
        id: view

        anchors.fill: parent
        anchors.margins: 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: body.implicitHeight

        TextEdit {
            id: body

            width: view.width
            text: root.diff ? root.text.split("\n").map(root.paint).join("<br>") : root.text
            textFormat: root.diff ? TextEdit.RichText : TextEdit.PlainText
            readOnly: true
            selectByMouse: true
            color: Fluent.text2
            selectionColor: Fluent.accent
            selectedTextColor: Fluent.onAccent
            font.family: "monospace"
            font.pixelSize: 12
            wrapMode: TextEdit.WrapAnywhere
        }
    }
}
