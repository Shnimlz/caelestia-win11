pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils
import qs.modules.nexus.fluent
import qs.modules.win11

// Red, volumen y batería en un solo botón, como en Windows 11: abre la configuración rápida (Win+A).
// Qué iconos salen y en qué orden se elige en Configuración > Personalización > Barra de tareas.
StyledRect {
    id: root

    required property Item bar
    required property var popouts

    readonly property color colour: Colours.palette.onSurface
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property var shown: {
        const list = root.Config.bar.statusIcons.values.filter(e => e.enabled).map(e => String(e.id));
        return ["network", ...(list.includes("audio") ? [] : ["audio"]), ...list].filter((id, i, all) => all.indexOf(id) === i && look(id).icon + look(id).text !== "");
    }

    function look(id: string): var {
        const none = { icon: "", text: "" };
        switch (id) {
        case "network":
            return { icon: Net.icon, text: "" };
        case "audio":
            return { icon: Icons.getVolumeIcon(Audio.volume, Audio.muted), text: "" };
        case "microphone":
            return { icon: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted), text: "" };
        case "bluetooth":
            return { icon: !Bluetooth.defaultAdapter?.enabled ? "bluetooth_disabled" : Bluetooth.devices.values.some(d => d.connected) ? "bluetooth_connected" : "bluetooth", text: "" };
        case "kbLayout":
            return { icon: "", text: (Hypr.kbLayout ?? "").toUpperCase() };
        case "battery": // en un equipo de mesa no hay nada que enseñar
            return !battery?.isLaptopBattery ? none : { icon: Icons.getBatteryIcon(battery.percentage, [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(battery.state)), text: "" };
        case "lockStatus":
            return Hypr.capsLock ? { icon: "keyboard_capslock_badge", text: "" } : none;
        }
        return none;
    }

    function tip(): string {
        const net = Net.online ? `${Net.name}: ${L10n.t("con acceso a Internet")}` : L10n.t("Sin conexión");
        const vol = Audio.muted ? L10n.t("silenciado") : `${Math.round(Audio.volume * 100)}%`;
        return `${net}\n${Audio.sink?.description ?? L10n.t("Altavoces")}: ${vol}`;
    }

    implicitWidth: row.implicitWidth + 20
    implicitHeight: 36
    radius: Tokens.rounding.small
    color: Qt.alpha(Colours.palette.onSurface, QuickSettings.open ? 0.12 : mouse.pressed ? 0.05 : mouse.containsMouse ? 0.08 : 0)

    Behavior on color {
        CAnim {}
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 9

        Repeater {
            model: root.shown

            Item {
                id: cell

                required property string modelData
                readonly property var face: root.look(modelData)

                width: face.icon ? icon.implicitWidth : label.implicitWidth
                height: 20

                MaterialIcon {
                    id: icon

                    anchors.verticalCenter: parent.verticalCenter
                    visible: cell.face.icon !== ""
                    text: cell.face.icon
                    color: root.colour
                    fontStyle: Tokens.font.icon.medium
                }

                StyledText {
                    id: label

                    anchors.verticalCenter: parent.verticalCenter
                    visible: !icon.visible
                    text: cell.face.text
                    color: root.colour
                    font: Tokens.font.label.medium
                }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: event => {
            root.popouts.hasCurrent = false;
            if (event.button === Qt.MiddleButton)
                Audio.toggleMuted();
            else if (event.button === Qt.RightButton)
                TaskbarMenu.quick(root);
            else
                QuickSettings.toggle();
        }
        onContainsMouseChanged: BarTip.set(containsMouse ? root : null, () => root.tip())
    }
}
