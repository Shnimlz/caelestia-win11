pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    property Item bar: null
    property var barWrapper: null
    property var popouts: null

    readonly property var allDesktopApps: {
        const raw = DesktopEntries.applications.values;
        return [...raw].filter(a => a && !a.noDisplay);
    }

    function matchesEntry(entry: var, cls: string, initialCls: string): bool {
        if (!entry)
            return false;
        const c = (cls || initialCls || "").toLowerCase();
        if (!c)
            return false;

        const id = (entry.id ?? "").toLowerCase();
        const startup = (entry.startupClass ?? "").toLowerCase();
        if (id === c || (startup && startup === c))
            return true;

        // Match reverse-DNS last segment (e.g. com.mitchellh.ghostty -> ghostty)
        const dotParts = id.split(".");
        if (dotParts.length > 1 && dotParts[dotParts.length - 1] === c)
            return true;

        // Match versioned AppImage/package prefix (e.g. helium-0.16.5.1-x86_64 -> helium, antigravity-ide -> antigravity)
        const dashBase = id.split("-")[0];
        if (dashBase.length >= 4 && (dashBase === c || c.startsWith(dashBase)))
            return true;

        const lookedUp = DesktopEntries.heuristicLookup(cls || initialCls);
        if (lookedUp && lookedUp.id === entry.id)
            return true;

        return false;
    }

    function togglePin(appId: string): void {
        TaskbarPins.toggle(appId);
    }

    // Con `true`, iconPath devuelve "" si el tema no tiene el icono y se usa el de reserva; con ""
    // como segundo argumento devolvía una ruta inexistente y salía el cuadro magenta.
    function windowIcon(cls: string, entry: var): string {
        const steam = cls.match(/^steam_app_(\d+)$/);
        return (entry?.icon ? Quickshell.iconPath(entry.icon, true) : "") || (steam ? Quickshell.iconPath(`steam_icon_${steam[1]}`, true) : "");
    }

    // Centro del botón de una ventana, en coordenadas de pantalla: hacia ahí vuela al minimizarse
    function iconPoint(toplevel: var): var {
        const i = taskbarItems.findIndex(item => item.windows.includes(toplevel));
        const btn = i >= 0 ? buttons.itemAt(i) : null;
        return btn ? btn.mapToItem(null, btn.width / 2, btn.height / 2) : null;
    }

    function openPreview(btn: Item, item: var): void {
        if (!root.barWrapper || !root.popouts || !root.bar || item.windows.length === 0)
            return;
        root.barWrapper.taskbarContextItem = item;
        root.popouts.currentName = "taskbarpreview";
        root.popouts.currentCenter = btn.mapToItem(root.bar, btn.width / 2, 0).x;
        root.popouts.hasCurrent = true;
    }

    readonly property bool previewOpen: (popouts?.hasCurrent ?? false) && popouts.currentName === "taskbarpreview"
    property Item hovered: null

    onHoveredChanged: {
        // Con una miniatura ya abierta, pasar a otro icono la cambia al instante
        if (hovered && previewOpen)
            openPreview(hovered, hovered.modelData);
    }

    Component.onCompleted: Hooks.setFunction("taskbar.iconPoint", "shni/taskbar", t => root.iconPoint(t))
    Component.onDestruction: Hooks.clearFunction("taskbar.iconPoint", "shni/taskbar")

    Timer {
        interval: 380
        running: root.hovered !== null && !root.previewOpen && !(root.popouts?.hasCurrent ?? false) && !(ShellState.forActive()?.launcher ?? false)
        onTriggered: root.openPreview(root.hovered, root.hovered.modelData)
    }

    Timer {
        interval: 260
        running: root.previewOpen && root.hovered === null && !(root.barWrapper?.previewHovered ?? false)
        onTriggered: root.popouts.hasCurrent = false
    }

    // Build unified Windows 11 taskbar items: ONLY TaskbarPins.apps (independent from Start Menu) + currently open windows
    readonly property var taskbarItems: {
        const apps = root.allDesktopApps;
        const favs = [...(TaskbarPins.apps ?? [])];
        const openWins = Hypr.toplevels.values.filter(t => !Hypr.isToplevelIgnored(t, GlobalConfig.bar.workspaces.ignoredTags));

        const items = [];
        const pinnedEntries = [];
        const pinnedIds = new Set();

        // 1. Add user favourites in the exact order configured in favouriteApps
        for (let f = 0; f < favs.length; f++) {
            const favPattern = favs[f];
            for (let i = 0; i < apps.length; i++) {
                const entry = apps[i];
                if (!entry || pinnedIds.has(entry.id))
                    continue;
                if (entry.id === favPattern || Strings.testRegexList([favPattern], entry.id)) {
                    pinnedEntries.push(entry);
                    pinnedIds.add(entry.id);
                    break;
                }
            }
        }

        for (let i = 0; i < pinnedEntries.length; i++) {
            const entry = pinnedEntries[i];
            items.push({
                key: entry.id,
                appId: entry.id,
                name: entry.name,
                iconSource: Quickshell.iconPath(entry.icon, true),
                fallbackIcon: "apps",
                entry: entry,
                windows: [],
                isPinned: true
            });
        }

        // 2. Match running windows to pinned items or append as running unpinned items
        for (let i = 0; i < openWins.length; i++) {
            const win = openWins[i];
            const ipc = win.lastIpcObject;
            const cls = ipc?.class ?? "";
            const initialCls = ipc?.initialClass ?? "";
            if (!cls && !initialCls)
                continue;

            let target = null;
            for (let j = 0; j < items.length; j++) {
                const candidate = items[j];
                if (candidate.entry && root.matchesEntry(candidate.entry, cls, initialCls)) {
                    target = candidate;
                    break;
                }
                if (candidate.key.toLowerCase() === cls.toLowerCase()) {
                    target = candidate;
                    break;
                }
            }

            if (target) {
                target.windows.push(win);
            } else {
                const lookedUp = DesktopEntries.heuristicLookup(cls || initialCls);
                const resolvedId = lookedUp?.id ?? cls;
                items.push({
                    key: resolvedId,
                    appId: lookedUp?.id ?? "",
                    name: lookedUp?.name || ipc?.title || cls,
                    iconSource: root.windowIcon(cls, lookedUp),
                    fallbackIcon: Icons.getAppCategoryIcon(cls, "web_asset"),
                    entry: lookedUp ?? null,
                    windows: [win],
                    isPinned: false
                });
            }
        }

        return items;
    }

    implicitWidth: row.implicitWidth
    implicitHeight: 40

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: 4

        Repeater {
            id: buttons

            model: root.taskbarItems

            delegate: StyledRect {
                id: appBtn

                required property var modelData
                required property int index

                readonly property var winList: modelData.windows ?? []
                readonly property bool isRunning: winList.length > 0
                readonly property bool isMultiWindow: winList.length > 1
                readonly property bool isFocused: {
                    const activeTl = Hypr.activeToplevel;
                    if (!activeTl || winList.length === 0)
                        return false;
                    const activeAddr = activeTl.lastIpcObject?.address ?? "";
                    for (let i = 0; i < winList.length; i++) {
                        const w = winList[i];
                        if (w === activeTl)
                            return true;
                        if (activeAddr !== "" && w.lastIpcObject?.address === activeAddr)
                            return true;
                    }
                    return false;
                }

                implicitWidth: 38
                implicitHeight: 38
                radius: Tokens.rounding.small

                color: isFocused ? Qt.alpha(Colours.tPalette.surfaceContainerHighest, 0.85) : "transparent"

                Behavior on color {
                    CAnim {}
                }

                Component.onDestruction: {
                    if (root.hovered === appBtn)
                        root.hovered = null;
                }

                ShaderEffectSource {
                    id: iconTexture

                    sourceItem: iconBox
                    visible: false
                    mipmap: true
                    textureSize: Qt.size(32, 32)
                }

                ShaderEffect {
                    property var source: iconTexture
                    property real hover: mouse.containsMouse ? 1 : 0
                    property real glass: appBtn.isFocused ? 1 : appBtn.isRunning ? 0.55 : 0
                    property real radius: appBtn.radius
                    property point mouse: Qt.point(mouse.mouseX, mouse.mouseY)
                    property size size: Qt.size(width, height)

                    anchors.fill: parent
                    fragmentShader: Qt.resolvedUrl("shaders/hottrack.frag.qsb")

                    Behavior on hover {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                    Behavior on glass {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                    onContainsMouseChanged: {
                        if (containsMouse)
                            root.hovered = appBtn;
                        else if (root.hovered === appBtn)
                            root.hovered = null;
                    }

                    onClicked: event => {
                        const wins = appBtn.winList;
                        const entry = appBtn.modelData.entry;

                        // Right click -> Open Windows 11 Taskbar Context Menu popout above icon
                        if (event.button === Qt.RightButton) {
                            if (root.barWrapper && root.popouts && root.bar) {
                                root.barWrapper.taskbarContextItem = appBtn.modelData;
                                root.popouts.currentName = "taskbarappmenu";
                                root.popouts.currentCenter = Qt.binding(() => appBtn.mapToItem(root.bar, appBtn.implicitWidth / 2, 0).x);
                                root.popouts.hasCurrent = true;
                            } else {
                                const idToPin = appBtn.modelData.appId || entry?.id || "";
                                if (idToPin)
                                    root.togglePin(idToPin);
                            }
                            return;
                        }

                        // Middle click or not running -> launch new instance
                        if (event.button === Qt.MiddleButton || wins.length === 0) {
                            if (entry)
                                Apps.launch(entry);
                            return;
                        }

                        if (root.previewOpen)
                            root.popouts.hasCurrent = false;

                        // Como en Windows: clic en la ventana activa la minimiza, y en una minimizada la trae
                        if (wins.length === 1 && Hooks.call("aero.toggle", [wins[0]]) === true)
                            return;

                        // Left click on running app -> focus or cycle windows
                        const activeTl = Hypr.activeToplevel;
                        const activeAddr = activeTl?.lastIpcObject?.address ?? "";
                        let targetIdx = 0;
                        const currentFocusedIdx = wins.findIndex(w => w === activeTl || (activeAddr !== "" && w.lastIpcObject?.address === activeAddr));
                        if (currentFocusedIdx >= 0 && wins.length > 1) {
                            targetIdx = (currentFocusedIdx + 1) % wins.length;
                        }

                        const targetWin = wins[targetIdx];
                        if (!targetWin)
                            return;

                        if (Hooks.hasFunction("aero.activate")) {
                            Hooks.call("aero.activate", [targetWin]);
                            return;
                        }

                        if (targetWin.workspace?.id && targetWin.workspace.id !== Hypr.activeWsNumber) {
                            Hypr.focusWorkspace(targetWin.workspace.id);
                        }
                        if (targetWin.wayland) {
                            targetWin.wayland.activate();
                        } else if (targetWin.lastIpcObject?.address) {
                            const addr = targetWin.lastIpcObject.address;
                            Hypr.dispatch(`hl.dsp.focus({ window = ${Hypr.luaString("address:" + addr)} })`);
                        }
                    }
                }

                // Icon container with Windows 11 spring press/hover animation
                Item {
                    id: iconBox

                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    width: 22
                    height: 22
                    scale: mouse.pressed ? 0.86 : (mouse.containsMouse ? 1.08 : 1.0)

                    Behavior on scale {
                        Anim {
                            type: Anim.FastSpatial
                        }
                    }

                    IconImage {
                        id: appIcon

                        anchors.fill: parent
                        asynchronous: false
                        visible: String(appBtn.modelData.iconSource).length > 0
                        source: appBtn.modelData.iconSource || ""
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        text: appBtn.modelData.fallbackIcon || "apps"
                        color: appBtn.isFocused ? Colours.palette.primary : Colours.palette.onSurface
                        fontStyle: Tokens.font.icon.medium
                    }
                }

                // Windows 11 Running / Active Bottom Pill Indicator
                Row {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 2

                    StyledRect {
                        implicitWidth: appBtn.isFocused ? 16 : (appBtn.isRunning ? 6 : 0)
                        implicitHeight: 3
                        radius: 2
                        color: appBtn.isFocused ? Colours.palette.primary : Colours.palette.outline
                        visible: appBtn.isRunning

                        Behavior on implicitWidth {
                            Anim {
                                type: Anim.FastSpatial
                            }
                        }

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    StyledRect {
                        visible: appBtn.isMultiWindow
                        implicitWidth: 3
                        implicitHeight: 3
                        radius: 1.5
                        color: Colours.palette.outline
                    }
                }
            }
        }
    }
}
