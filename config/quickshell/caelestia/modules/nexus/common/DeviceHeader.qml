pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Cabecera de Inicio y Sistema: miniatura del escritorio, nombre del equipo, red y actualizaciones
Item {
    id: root

    required property NexusState nState
    property bool showActions: true

    Layout.fillWidth: true
    Layout.bottomMargin: 20
    implicitHeight: 88

    Item {
        id: thumb

        width: 130
        height: 78

        DesktopThumb {
            anchors.fill: parent
            anchors.margins: 0
        }
    }

    Column {
        anchors.left: thumb.right
        anchors.leftMargin: 16
        anchors.right: status.left
        anchors.rightMargin: 16
        y: 4
        spacing: 1

        StyledText {
            width: parent.width
            text: SysInfo.hostname
            font: Fluent.font(20, Font.DemiBold)
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            text: SysInfo.device || SysInfo.osPrettyName
            elide: Text.ElideRight
        }

        LinkText {
            text: "Cambiar nombre"
            onClicked: rename.open = true
        }
    }

    Row {
        id: status

        anchors.right: parent.right
        y: 8
        visible: root.showActions && root.width > 620
        spacing: 24

        Badge {
            icon: "network"
            title: Nmcli.activeEthernet ? "Ethernet" : Nmcli.active?.ssid ?? "Red"
            line: Nmcli.activeEthernet || Nmcli.active ? "Conectado" : "Sin conexión"
            onClicked: root.nState.open("network")
        }

        Badge {
            icon: "updates"
            title: "Linux Update"
            line: Updates.checking ? "Buscando…" : Updates.checked ? Updates.count > 0 ? `${Updates.count} disponibles` : "Estás al día" : "Sin comprobar"
            onClicked: root.nState.open("updates")
        }
    }

    ContentDialog {
        id: rename

        property string value

        title: "Cambiar el nombre de este equipo"
        message: "Puedes usar letras, números y guiones. Hyprland te pedirá la contraseña para guardarlo."
        acceptLabel: "Cambiar"
        acceptAllowed: /^[A-Za-z0-9]([A-Za-z0-9-]{0,62}[A-Za-z0-9])?$/.test(value) && value !== SysInfo.hostname
        onAccepted: Terminal.run(`hostnamectl hostname '${value}'`, `Nuevo nombre: ${value}`)
        content: StyledTextField {
            text: SysInfo.hostname
            onTextChanged: rename.value = text
            Component.onCompleted: rename.value = text
        }
    }

    component Badge: Item {
        id: badge

        property string icon
        property string title
        property string line

        signal clicked

        width: row.width + 16
        height: 48

        StateLayer {
            onClicked: badge.clicked()
        }

        Row {
            id: row

            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                sourceSize: Qt.size(48, 48)
                source: Qt.resolvedUrl(`../icons/${badge.icon}.svg`)
            }

            Column {
                StyledText {
                    text: badge.title
                }

                StyledText {
                    text: badge.line
                    color: Fluent.text2
                    font: Fluent.font(12)
                }
            }
        }
    }
}
