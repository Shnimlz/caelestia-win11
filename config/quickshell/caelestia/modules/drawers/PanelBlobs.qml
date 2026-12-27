pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.bar as Bar

Item {
    id: root

    required property Panels panels
    required property Bar.BarWrapper bar
    required property color color
    required property real smoothing
    required property real deformScale
    required property real borderThickness
    required property real borderRounding
    required property real sdfBorderOffset

    readonly property string barPosition: Hooks.barPosition(Config)

    readonly property alias dashboard: dashBg
    readonly property alias launcher: launcherBg
    readonly property alias session: sessionBg
    readonly property alias sidebar: sidebarBg
    readonly property alias osd: osdBg
    readonly property alias notifications: notifsBg
    readonly property alias utilities: utilsBg
    readonly property alias popouts: popoutBg

    BlobGroup {
        id: blobGroup

        color: root.color
        smoothing: root.smoothing
    }

    BlobInvertedRect {
        anchors.fill: parent
        anchors.margins: -50 // Make border thicker to smooth out bulge from closed drawers
        group: blobGroup
        radius: root.borderRounding
        // The bar can sit on any edge (`Hooks.barPosition`); that edge gets the bar's thickness
        borderLeft: (root.barPosition === "left" ? root.bar.implicitWidth : root.borderThickness) - anchors.margins - root.sdfBorderOffset
        borderRight: (root.barPosition === "right" ? root.bar.implicitWidth : root.borderThickness) - anchors.margins - root.sdfBorderOffset
        borderTop: (root.barPosition === "top" ? root.bar.implicitHeight : root.borderThickness) - anchors.margins - root.sdfBorderOffset
        borderBottom: (root.barPosition === "bottom" ? root.bar.implicitHeight : root.borderThickness) - anchors.margins - root.sdfBorderOffset
    }

    PanelBg {
        id: dashBg

        panel: root.panels.dashboard
        deformAmount: 0.1
    }

    PanelBg {
        id: launcherBg

        // Inicio flota como en Windows 11 y pinta su propio fondo
        panel: root.panels.launcher
        group: null
        visible: false
    }

    PanelBg {
        id: sessionBg

        panel: root.panels.sessionWrapper
        deformAmount: 0.2
        x: root.panels.sessionWrapper.x + root.panels.session.x + root.borderThickness
        implicitWidth: root.panels.session.width
    }

    PanelBg {
        id: sidebarBg

        panel: root.panels.sidebar
        deformAmount: 0.03
        implicitHeight: panel.height * (1 / rawDeformMatrix.m22) + 2
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [utilsBg]
        bottomLeftRadius: Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius
    }

    PanelBg {
        id: osdBg

        panel: root.panels.osdWrapper
        deformAmount: 0.25
        x: root.panels.osdWrapper.x + root.borderThickness
        implicitWidth: root.panels.osdWrapper.width
    }

    PanelBg {
        id: notifsBg

        panel: root.panels.notifications
    }

    PanelBg {
        id: utilsBg

        panel: root.panels.utilities
        deformAmount: root.panels.sidebar.visible ? 0.1 : 0.15
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [sidebarBg]
        topLeftRadius: Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius
    }

    PanelBg {
        id: popoutBg

        // Alto de más hacia abajo, para que el panel deformado no se despegue de la barra
        property real extraHeight: root.panels.popouts.isDetached ? 0 : 0.2

        panel: root.panels.popoutsWrapper
        deformAmount: root.panels.popouts.isDetached ? 0.05 : root.panels.popouts.hasCurrent ? 0.15 : 0.1
        implicitHeight: root.panels.popoutsWrapper.height * (1 + extraHeight)

        Behavior on extraHeight {
            Anim {}
        }
    }

    component PanelBg: BlobRect {
        required property Item panel
        property real deformAmount: 0.15

        visible: panel.visible
        group: panel.visible ? blobGroup : null
        x: panel.x + root.borderThickness
        y: panel.y + root.borderThickness
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: Tokens.rounding.extraLarge
        deformScale: (deformAmount * root.deformScale) / 10000
    }
}
