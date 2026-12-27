import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.State
import qs.components
import qs.services
import qs.modules.win11

// Campana de Windows 11: abre las notificaciones; se rellena si hay alguna y cambia con «No molestar»
StyledRect {
    id: root

    required property ScreenState screenState
    readonly property int count: Notifs.list.length

    implicitWidth: 34
    implicitHeight: 36
    radius: Tokens.rounding.small
    color: Qt.alpha(Colours.palette.onSurface, screenState.sidebar ? 0.12 : mouse.containsMouse ? 0.08 : 0)

    Behavior on color {
        CAnim {}
    }

    MaterialIcon {
        anchors.centerIn: parent
        text: PersistentState.doNotDisturb ? "notifications_paused" : "notifications"
        fill: root.count > 0 ? 1 : 0
        color: root.count > 0 && !PersistentState.doNotDisturb ? Colours.palette.primary : Colours.palette.onSurface
        fontStyle: Tokens.font.icon.medium
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                PersistentState.doNotDisturb = !PersistentState.doNotDisturb;
            else
                root.screenState.sidebar = !root.screenState.sidebar;
        }
        onContainsMouseChanged: BarTip.set(containsMouse ? root : null, () => PersistentState.doNotDisturb ? L10n.t("No molestar está activado") : root.count === 0 ? L10n.t("No hay notificaciones nuevas") : L10n.n(root.count, "%1 notificación", "%1 notificaciones"))
    }
}
