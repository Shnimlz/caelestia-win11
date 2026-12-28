pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.components
import qs.modules.launcher.services
import qs.modules.nexus.fluent

Item {
    id: root

    required property PopoutState popouts
    required property var bar

    readonly property var itemData: bar?.taskbarContextItem ?? null
    readonly property string appId: itemData?.appId ?? itemData?.entry?.id ?? ""
    readonly property var winList: itemData?.windows ?? []
    readonly property bool isRunning: winList.length > 0

    readonly property bool isPinned: {
        const _deps = TaskbarPins.apps;
        return TaskbarPins.isPinned(appId);
    }

    readonly property int pinnedIndex: {
        const _deps = TaskbarPins.apps;
        return TaskbarPins.indexOf(appId);
    }

    readonly property int pinnedCount: (TaskbarPins.apps ?? []).length

    // Barra de título con — ☐ ✕ (solo en el modo Windows): si se adivinó mal, aquí se corrige para esa aplicación
    readonly property string windowClass: winList[0]?.lastIpcObject?.class ?? ""
    readonly property bool hasBar: HyprSettings.get("windows.bars", {})[windowClass] ?? (winList[0]?.lastIpcObject?.tags ?? []).some(t => t.replace("*", "") === "modo_barra")

    function toggleBar(): void {
        HyprSettings.set("windows.bars", Object.assign({}, HyprSettings.get("windows.bars", {}), { [windowClass]: !hasBar }));
        closeMenu();
    }

    function closeMenu(): void {
        root.popouts.hasCurrent = false;
    }

    function togglePin(): void {
        if (!appId)
            return;
        TaskbarPins.toggle(appId);
        closeMenu();
    }

    function movePin(delta: int): void {
        if (!appId)
            return;
        TaskbarPins.move(appId, delta);
        closeMenu();
    }

    function closeWindows(): void {
        for (let i = 0; i < winList.length; i++) {
            const w = winList[i];
            if (w?.wayland && w.wayland.close) {
                w.wayland.close();
            } else if (w?.lastIpcObject?.address) {
                const addr = w.lastIpcObject.address;
                Hypr.dispatch(`hl.dsp.window.kill({ window = ${Hypr.luaString("address:" + addr)} })`);
            }
        }
        closeMenu();
    }

    implicitWidth: 236
    implicitHeight: menuCol.implicitHeight

    ColumnLayout {
        id: menuCol

        anchors.fill: parent
        spacing: 2

        // App Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.bottomMargin: 4
            spacing: 10

            IconImage {
                asynchronous: false
                visible: String(root.itemData?.iconSource ?? "").length > 0
                source: root.itemData?.iconSource || ""
                implicitSize: 20
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
            }

            StyledText {
                Layout.fillWidth: true
                text: root.itemData?.name ?? L10n.t("Aplicación")
                font: Tokens.font.label.large
                color: Colours.palette.onSurface
                elide: Text.ElideRight
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.bottomMargin: 2
            height: 1
            color: Qt.alpha(Colours.palette.outlineVariant, 0.45)
        }

        MenuOption {
            visible: root.itemData?.entry !== null && root.itemData?.entry !== undefined
            iconName: "open_in_new"
            label: root.isRunning ? L10n.t("Nueva ventana") : L10n.t("Abrir aplicación")
            onTriggered: {
                if (root.itemData?.entry)
                    Apps.launch(root.itemData.entry);
                root.closeMenu();
            }
        }

        MenuOption {
            visible: root.appId !== ""
            iconName: root.isPinned ? "keep_off" : "push_pin"
            iconFill: root.isPinned ? 0 : 1
            accent: !root.isPinned
            label: root.isPinned ? L10n.t("Desanclar de la barra") : L10n.t("Anclar a la barra")
            onTriggered: root.togglePin()
        }

        MenuOption {
            visible: root.isPinned && root.pinnedIndex > 0
            iconName: "arrow_back"
            label: L10n.t("Mover a la izquierda")
            onTriggered: root.movePin(-1)
        }

        MenuOption {
            visible: root.isPinned && root.pinnedIndex >= 0 && root.pinnedIndex < root.pinnedCount - 1
            iconName: "arrow_forward"
            label: L10n.t("Mover a la derecha")
            onTriggered: root.movePin(1)
        }

        MenuOption {
            visible: root.windowClass !== "" && HyprSettings.get("windows.mode", "normal") === "windows"
            iconName: "toolbar"
            label: root.hasBar ? L10n.t("Quitar la barra de título") : L10n.t("Poner la barra de título")
            onTriggered: root.toggleBar()
        }

        Rectangle {
            visible: root.isRunning
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            height: 1
            color: Qt.alpha(Colours.palette.outlineVariant, 0.35)
        }

        MenuOption {
            visible: root.isRunning
            iconName: "close"
            danger: true
            label: root.winList.length > 1 ? L10n.t("Cerrar ventanas (%1)").arg(root.winList.length) : L10n.t("Cerrar ventana")
            onTriggered: root.closeWindows()
        }
    }

    component MenuOption: StyledRect {
        id: opt

        required property string iconName
        required property string label
        property int iconFill: 0
        property bool accent: false
        property bool danger: false

        signal triggered()

        Layout.fillWidth: true
        implicitHeight: 34
        radius: Tokens.rounding.small
        color: {
            if (!optMouse.containsMouse)
                return "transparent";
            if (opt.danger)
                return Qt.alpha(Colours.palette.error, 0.16);
            if (opt.accent)
                return Qt.alpha(Colours.palette.primary, 0.16);
            return Qt.alpha(Colours.palette.onSurface, 0.09);
        }

        Behavior on color {
            CAnim {}
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10

            MaterialIcon {
                text: opt.iconName
                fill: opt.iconFill
                color: {
                    if (opt.danger)
                        return Colours.palette.error;
                    if (opt.accent || optMouse.containsMouse)
                        return Colours.palette.primary;
                    return Colours.palette.onSurfaceVariant;
                }
                fontStyle: Tokens.font.icon.small
                Layout.alignment: Qt.AlignVCenter
            }

            StyledText {
                Layout.fillWidth: true
                text: opt.label
                font: Tokens.font.body.small
                color: {
                    if (opt.danger)
                        return Colours.palette.error;
                    if (opt.accent)
                        return Colours.palette.primary;
                    return Colours.palette.onSurface;
                }
                elide: Text.ElideRight
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: optMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: opt.triggered()
        }
    }
}
