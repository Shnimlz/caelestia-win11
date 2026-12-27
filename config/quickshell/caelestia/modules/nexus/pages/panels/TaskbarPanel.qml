pragma ComponentBehavior: Bound

import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: Es.tr("Taskbar")
    isSubPage: true

    // Bar sides. The shell can draw the bar on any edge, but which edge is in use is decided by a
    // plugin through the `bar.position` hook, so the row below only appears while one offers
    // `bar.setPosition`.
    readonly property list<MenuItem> sideItems: [
        MenuItem {
            icon: "west"
            text: Es.tr("Left")
            value: "left"
        },
        MenuItem {
            icon: "east"
            text: Es.tr("Right")
            value: "right"
        },
        MenuItem {
            icon: "north"
            text: Es.tr("Top")
            value: "top"
        },
        MenuItem {
            icon: "south"
            text: Es.tr("Bottom")
            value: "bottom"
        }
    ]

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: 4

        // Position. Stock dropdown (same widget as Language & region → Clock format): the value
        // comes from the hook, the choice goes back through it, so the plugin keeps owning the
        // setting. Kept first on the page because it changes the whole layout.
        SectionHeader {
            visible: Hooks.hasFunction("bar.setPosition")
            first: true
            text: Es.tr("Position")
        }

        SelectRow {
            visible: Hooks.hasFunction("bar.setPosition")
            first: true
            last: true
            label: Es.tr("Bar position")
            subtext: Es.tr("Screen edge the taskbar sits on")
            menuItems: root.sideItems
            active: root.sideItems.find(item => item.value === Hooks.value("bar.position", GlobalConfig.bar.position)) ?? root.sideItems[0]
            onSelected: item => Hooks.call("bar.setPosition", [item.value])
        }

        // Behaviour
        SectionHeader {
            first: !Hooks.hasFunction("bar.setPosition")
            text: Es.tr("Behaviour")
        }

        ToggleRow {
            first: true
            text: Es.tr("Persistent")
            subtext: Es.tr("Keep the bar visible at all times")
            checked: Config.bar.persistent
            onToggled: GlobalConfig.bar.persistent = checked
        }

        ToggleRow {
            text: Es.tr("Show on hover")
            subtext: Es.tr("Reveal the bar when the cursor reaches the screen edge")
            checked: Config.bar.showOnHover
            onToggled: GlobalConfig.bar.showOnHover = checked
        }

        StepperRow {
            last: true
            label: Es.tr("Drag threshold")
            subtext: Es.tr("Pixels dragged before the bar reveals")
            value: Config.bar.dragThreshold
            from: 0
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.bar.dragThreshold = v
        }

        // Components
        SectionHeader {
            text: Es.tr("Components")
        }

        NavRow {
            first: true
            icon: "workspaces"
            text: Es.tr("Workspaces")
            subtext: Es.tr("Indicators, window icons")
            onClicked: root.nState.openSubPage("barra.areas")
        }

        NavRow {
            icon: "web_asset"
            text: Es.tr("Active window")
            subtext: Es.tr("Title display, popout")
            onClicked: root.nState.openSubPage("barra.ventana")
        }

        NavRow {
            icon: "widgets"
            text: Es.tr("Tray")
            subtext: Es.tr("System tray icons")
            onClicked: root.nState.openSubPage("barra.bandeja")
        }

        NavRow {
            icon: "signal_cellular_alt"
            text: Es.tr("Status icons")
            subtext: Es.tr("Visible indicators")
            onClicked: root.nState.openSubPage("barra.iconos")
        }

        NavRow {
            last: true
            icon: "schedule"
            text: Es.tr("Clock")
            subtext: Es.tr("Date, icon, background")
            onClicked: root.nState.openSubPage("barra.reloj")
        }

        // Scroll actions
        SectionHeader {
            text: Es.tr("Scroll actions")
        }

        ToggleRow {
            first: true
            text: Es.tr("Workspaces")
            subtext: Es.tr("Scroll over the workspace indicator to switch workspaces")
            checked: Config.bar.scrollActions.workspaces
            onToggled: GlobalConfig.bar.scrollActions.workspaces = checked
        }

        ToggleRow {
            text: Es.tr("Volume")
            subtext: Es.tr("Scroll on the top half of the bar to adjust volume")
            checked: Config.bar.scrollActions.volume
            onToggled: GlobalConfig.bar.scrollActions.volume = checked
        }

        ToggleRow {
            last: true
            text: Es.tr("Brightness")
            subtext: Es.tr("Scroll on the bottom half of the bar to adjust brightness")
            checked: Config.bar.scrollActions.brightness
            onToggled: GlobalConfig.bar.scrollActions.brightness = checked
        }

        // Page extensions, e.g. a plugin that exposes the bar position it owns.
        PluginPageExtensions {
            Layout.fillWidth: true
            page: "taskbar"
        }
    }
}
