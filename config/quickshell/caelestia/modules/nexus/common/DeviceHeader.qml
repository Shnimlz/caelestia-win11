pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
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

    Component.onCompleted: Net.refresh()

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
            text: L10n.t("Cambiar nombre")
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
            title: Net.wired ? L10n.t("Ethernet") : Nmcli.active?.ssid ?? Net.kind
            line: Net.online ? L10n.t("Conectado") : L10n.t("Sin conexión")
            onClicked: root.nState.open("network")
        }

        Badge {
            icon: "updates"
            title: "Linux Update"
            line: Updates.checking ? L10n.t("Buscando…") : Updates.checked ? Updates.count > 0 ? L10n.t("%1 disponibles").arg(Updates.count) : L10n.t("Estás al día") : L10n.t("Sin comprobar")
            onClicked: root.nState.open("updates")
        }
    }

    ContentDialog {
        id: rename

        property string value

        title: L10n.t("Cambiar el nombre de este equipo")
        message: L10n.t("Puedes usar letras, números y guiones. El sistema te pedirá la contraseña.")
        acceptLabel: L10n.t("Cambiar")
        acceptAllowed: /^[A-Za-z0-9]([A-Za-z0-9-]{0,62}[A-Za-z0-9])?$/.test(value) && value !== SysInfo.hostname
        onAccepted: Quickshell.execDetached(["hostnamectl", "hostname", value])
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
