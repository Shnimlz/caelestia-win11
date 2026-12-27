import QtQuick
import Caelestia.Scheme
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Miniatura de un tema (esquema de color de Caelestia)
Item {
    id: root

    required property var modelData
    readonly property bool selected: Colours.scheme === modelData.name && (modelData.name === "dynamic" || Colours.flavour === modelData.flavour)
    readonly property string label: {
        if (modelData.name === "dynamic")
            return L10n.t("Del fondo");
        const n = modelData.name[0].toUpperCase() + modelData.name.slice(1);
        return ["default", "main"].includes(modelData.flavour) ? n : `${n} ${modelData.flavour}`;
    }

    implicitWidth: 120
    implicitHeight: 72

    SchemeOpener {
        id: opener

        name: root.modelData.name
        flavour: root.modelData.flavour
        mode: [...root.modelData.modes].includes(Colours.mode) ? Colours.mode : root.modelData.modes[0]
    }

    DesktopThumb {
        anchors.fill: parent
        wallpaper: ""
        window: opener.palette.surfaceContainer
        accent: opener.palette.primary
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
        onClicked: Colours.setScheme(root.modelData.name, root.modelData.flavour)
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
