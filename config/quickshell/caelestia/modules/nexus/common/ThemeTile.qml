import QtQuick
import Quickshell
import qs.modules.launcher.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Miniatura de un tema (esquema de color de Caelestia)
Item {
    id: root

    required property var modelData
    readonly property bool selected: Schemes.currentScheme === `${modelData.name} ${modelData.flavour}`
    readonly property string label: {
        const n = modelData.name === "dynamic" ? "Del fondo" : modelData.name[0].toUpperCase() + modelData.name.slice(1);
        return ["default", "main"].includes(modelData.flavour) ? n : `${n} ${modelData.flavour}`;
    }

    implicitWidth: 120
    implicitHeight: 72

    DesktopThumb {
        anchors.fill: parent
        wallpaper: ""
        window: `#${root.modelData.colours.surfaceContainer ?? root.modelData.colours.surface}`
        accent: `#${root.modelData.colours.primary}`
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 8
        color: "transparent"
        border.width: root.selected ? 2 : mouse.containsMouse ? 1 : 0
        border.color: root.selected ? Fluent.accent : Fluent.strongStroke
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            Quickshell.execDetached(["caelestia", "scheme", "set", "-n", root.modelData.name, "-f", root.modelData.flavour]);
            Schemes.currentScheme = `${root.modelData.name} ${root.modelData.flavour}`;
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 4
        visible: mouse.containsMouse
        z: 5
        width: tip.implicitWidth + 16
        height: 24
        radius: 4
        color: Fluent.flyout
        border.width: 1
        border.color: Fluent.flyoutStroke

        StyledText {
            id: tip

            anchors.centerIn: parent
            text: root.label
            font: Fluent.font(12)
        }
    }
}
