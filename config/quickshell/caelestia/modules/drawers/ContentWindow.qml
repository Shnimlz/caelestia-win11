pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.State
import qs.components
import qs.components.containers
import qs.services
import qs.modules.bar

StyledWindow {
    id: root

    readonly property alias bar: bar
    readonly property alias interactionWrapper: interactions
    readonly property alias panelBlobs: blobs

    readonly property ScreenState screenState: ShellState.forScreen(screen)

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property bool hasSpecialWorkspace: (monitor?.lastIpcObject.specialWorkspace?.name.length ?? 0) > 0
    readonly property bool hasFullscreenOnNormalWs: monitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false
    readonly property bool hasFullscreen: {
        if (hasSpecialWorkspace) {
            const specialName = monitor?.lastIpcObject.specialWorkspace?.name;
            if (!specialName)
                return false;
            const specialWs = Hypr.workspaces.values.find(ws => ws.name === specialName);
            return specialWs?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false;
        }
        return hasFullscreenOnNormalWs;
    }

    property real fsTransitionProg: hasFullscreen ? 1 : 0
    readonly property real sdfBorderOffset: 2 * fsTransitionProg
    readonly property real borderThickness: contentItem.Config.border.thickness * (1 - fsTransitionProg)
    readonly property real borderRounding: contentItem.Config.border.rounding * (1 - fsTransitionProg)
    readonly property real shadowOpacity: 0.7 * (1 - fsTransitionProg)
    readonly property real borderLayoutThickness: hasFullscreen ? 0 : contentItem.Config.border.thickness
    readonly property bool panelsAboveToplevels: !hasFullscreen || WlrLayershell.layer === WlrLayer.Overlay

    property color surfaceColour: Colours.tPalette.surface

    readonly property int dragMaskPadding: {
        if (focusGrab.active || panels.popouts.isDetached)
            return 0;

        if (monitor?.lastIpcObject.specialWorkspace?.name || monitor?.activeWorkspace?.lastIpcObject.windows > 0)
            return 0;

        const thresholds = [];
        for (const panel of ["dashboard", "launcher", "session", "sidebar"])
            if (contentItem.Config[panel].enabled)
                thresholds.push(contentItem.Config[panel].dragThreshold);
        return Math.max(...thresholds);
    }

    onHasFullscreenChanged: {
        screenState.launcher = false;
        screenState.session = false;
        screenState.dashboard = false;
        panels.popouts.close();
    }

    // Inicio y los desplegables de la barra comparten sitio: abrir uno cierra el otro
    Connections {
        function onLauncherChanged(): void {
            if (root.screenState.launcher)
                panels.popouts.hasCurrent = false;
        }

        target: root.screenState
    }

    Connections {
        function onHasCurrentChanged(): void {
            if (panels.popouts.hasCurrent)
                root.screenState.launcher = false;
        }

        target: panels.popouts
    }

    name: "drawers"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: (fsTransitionProg > 0 && contentItem.Config.general.showOverFullscreen) || (hasSpecialWorkspace && hasFullscreenOnNormalWs) ? WlrLayer.Overlay : WlrLayer.Top
    // Los plugins con texto dentro de un panel piden el teclado con este gancho
    readonly property bool pluginKeyboardFocus: Hooks.any("drawers.wantsKeyboard", [root.screenState])
    // Un plugin que tapa la pantalla (la visita guiada) necesita recibir todos los clics
    readonly property bool overlayInput: Hooks.value("drawers.overlayInput", false) === true
    WlrLayershell.keyboardFocus: screenState.launcher || screenState.session || pluginKeyboardFocus ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: overlayInput ? fullRegion : hasFullscreen ? emptyRegion : regions

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    Behavior on fsTransitionProg {
        Anim {}
    }

    Behavior on surfaceColour {
        CAnim {}
    }

    Region {
        id: fullRegion

        width: root.width
        height: root.height
    }

    Region {
        id: emptyRegion

        x: panels.notifications.x + root.borderThickness
        y: panels.notifications.y + root.borderThickness
        width: panels.notifications.width
        height: panels.notifications.height

        Region {
            x: root.width - width
            y: panels.osdWrapper.y + root.borderThickness
            width: panels.osdWrapper.width * (1 - panels.osd.offsetScale) + root.borderThickness
            height: panels.osd.height
        }
    }

    Regions {
        id: regions

        bar: bar
        panels: panels
        win: root
    }

    HyprlandFocusGrab {
        id: focusGrab

        active: {
            const s = root.screenState;
            const conf = root.contentItem.Config;
            if ((s.launcher && conf.launcher.enabled) || (s.session && conf.session.enabled) || (s.sidebar && conf.sidebar.enabled) || (s.utilities && conf.utilities.enabled))
                return true;
            if (!conf.dashboard.showOnHover && s.dashboard && conf.dashboard.enabled)
                return true;
            // Las miniaturas se abren al pasar el ratón: no deben quitarle el teclado a la ventana activa
            if (panels.popouts.hasCurrent && panels.popouts.currentName !== "taskbarpreview")
                return true;
            return false;
        }
        windows: [root]
        onCleared: {
            root.screenState.launcher = false;
            root.screenState.session = false;
            root.screenState.sidebar = false;
            root.screenState.dashboard = false;
            root.screenState.utilities = false;
            panels.popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    // Apagado estilo XP: el escritorio pierde el color mientras el menú de sesión está abierto
    Loader {
        id: faded

        readonly property bool on: root.screenState.session && Config.session.enabled
        property real amount: 0

        anchors.fill: parent
        active: on || amount > 0
        onOnChanged: {
            fadeAnim.stop();
            fadeAnim.to = on ? 1 : 0;
            fadeAnim.duration = on ? 1600 : 350;
            fadeAnim.start();
        }

        NumberAnimation {
            id: fadeAnim

            target: faded
            property: "amount"
            easing.type: Easing.InOutQuad
        }

        sourceComponent: Item {
            ScreencopyView {
                id: desktopShot

                anchors.fill: parent
                captureSource: root.screen
                live: false
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                visible: desktopShot.hasContent
                source: desktopShot
                saturation: -faded.amount
                opacity: faded.on ? 1 : Math.min(1, faded.amount * 1.5)
            }
        }
    }

    StyledRect {
        anchors.fill: parent
        // A plugin session menu (`session.replaced`) brings its own backdrop
        opacity: (root.screenState.session && Config.session.enabled && Hooks.value("session.replaced", false) !== true) || panels.popouts.detachedMode !== "" ? 0.5 : 0
        color: "black"

        Behavior on opacity {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.surfaceColour.a
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            blurMax: 15
            shadowColor: Qt.alpha("black", Math.max(0, root.shadowOpacity))
        }

        PanelBlobs {
            id: blobs

            anchors.fill: parent
            panels: panels
            bar: bar
            color: root.surfaceColour
            smoothing: root.contentItem.Config.border.smoothing
            deformScale: Config.appearance.deformScale
            borderThickness: root.borderThickness
            borderRounding: root.borderRounding
            sdfBorderOffset: root.sdfBorderOffset
        }
    }

    Interactions {
        id: interactions

        screen: root.screen
        popouts: panels.popouts
        screenState: root.screenState
        panels: panels
        bar: bar
        borderThickness: root.borderLayoutThickness
        fullscreen: root.hasFullscreen

        Panels {
            id: panels

            screen: root.screen
            screenState: root.screenState
            bar: bar
            borderThickness: root.borderThickness
            fullscreen: root.hasFullscreen

            utilities.horizontalStretch: (blobs.sidebar.rawDeformMatrix.m11 - 1) / 2 + 1
            utilities.deformMatrix: blobs.utilities.rawDeformMatrix

            dashboard.transform: Matrix4x4 {
                matrix: blobs.dashboard.deformMatrix
            }
            session.transform: Matrix4x4 {
                matrix: blobs.session.deformMatrix
            }
            sidebar.transform: Matrix4x4 {
                matrix: blobs.sidebar.deformMatrix
            }
            osd.transform: Matrix4x4 {
                matrix: blobs.osd.deformMatrix
            }
            notifications.transform: Matrix4x4 {
                matrix: blobs.notifications.deformMatrix
            }
            utilities.transform: Matrix4x4 {
                matrix: blobs.utilities.deformMatrix
            }
            popouts.transform: Matrix4x4 {
                matrix: blobs.popouts.deformMatrix
            }
        }

        BarWrapper {
            id: bar

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            screen: root.screen
            screenState: root.screenState
            popouts: panels.popouts

            fullscreen: root.hasFullscreen
        }
    }

    // Plugin overlay host. `Hooks.inject("drawers.overlay", …)` instantiates a component inside
    // this drawer window, above the panels and the interaction layer, so a plugin can dim,
    // highlight and block input in the same scene (the welcome/tour overlay). The component must
    // declare `screen` and `screenState`; visibility and input masking are the plugin's decision.
    // The overlay must also register `drawers.holdOpen` while it blocks input, otherwise the
    // drawers close as soon as the pointer leaves them.
    Repeater {
        model: Hooks.slot("drawers.overlay")

        delegate: Loader {
            required property var modelData

            anchors.fill: parent
            z: 10000

            sourceComponent: modelData.component

            onLoaded: {
                for (const key in modelData.properties)
                    item[key] = modelData.properties[key];
                item.screen = root.screen;
                item.screenState = root.screenState;
            }
        }
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "rootWindow"
        component: root
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "interactionWrapper"
        component: interactions
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "bar"
        component: bar
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "panels"
        component: panels
    }
}
