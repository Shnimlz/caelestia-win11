import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

StyledText {
    property bool first

    Layout.fillWidth: true
    Layout.topMargin: first ? 0 : 24
    Layout.bottomMargin: 4
    font: Fluent.font(14, Font.DemiBold)
    elide: Text.ElideRight
}
