pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.services

StyledRect {
    id: root

    readonly property color colour: Colours.palette.onSurface
    readonly property color subColour: Colours.palette.onSurfaceVariant

    implicitWidth: layout.implicitWidth + 16
    implicitHeight: 36
    radius: Tokens.rounding.small

    color: mouse.containsMouse ? Qt.alpha(Colours.palette.onSurface, 0.08) : (Config.bar.clock.background ? Colours.tPalette.surfaceContainer : "transparent")

    Behavior on color {
        CAnim {}
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            const st = ShellState.forActive();
            if (!st)
                return;
            if (event.button === Qt.RightButton)
                st.dashboard = !st.dashboard;
            else
                st.sidebar = !st.sidebar;
        }
    }

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: -2

        StyledText {
            Layout.alignment: Qt.AlignRight
            text: `${Time.hourStr}:${Time.minuteStr}${Units.twelveHourClock ? " " + Time.amPmStr.toUpperCase() : ""}`
            font: Tokens.font.label.medium
            color: root.colour
        }

        StyledText {
            Layout.alignment: Qt.AlignRight
            text: Time.format("dd/MM/yyyy")
            font: Tokens.font.label.small
            color: root.subColour
        }
    }
}
