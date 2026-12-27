pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Plugins
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    // Quick toggles supplied by plugins. They are auto-added to the utilities card while the
    // plugin is enabled, so they are listed here to give the user a way to turn them off.
    readonly property var pluginToggles: {
        CUtils.dependency(Plugins.entryPointsRevision);
        return Plugins.entryPoints(EntryPointType.QuickToggle).slice().sort((a, b) => {
            const byOrder = (a.properties.order ?? 100) - (b.properties.order ?? 100);
            return byOrder !== 0 ? byOrder : (a.properties.name ?? "").localeCompare(b.properties.name ?? "");
        });
    }

    function isToggleOn(id: string, fallback = false): bool {
        const item = Config.utilities.quickToggles.values.find(t => t.id === id);
        return item?.enabled ?? fallback;
    }

    function setToggleOn(id: string, on: bool): void {
        const list = GlobalConfig.utilities.quickToggles;
        for (let i = 0; i < list.count; i++) {
            const item = list.at(i);
            if (item.id === id) {
                item.enabled = on;
                return;
            }
        }
        list.insert({
            id,
            enabled: on
        });
    }

    title: Es.tr("Utilities")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: 4

        // General
        SectionHeader {
            first: true
            text: Es.tr("General")
        }

        ToggleRow {
            first: true
            text: Es.trCtx("Enabled", "toggle label")
            subtext: Es.tr("Show the utilities panel")
            checked: Config.utilities.enabled
            onToggled: GlobalConfig.utilities.enabled = checked
        }

        ToggleRow {
            last: true
            text: Es.tr("Show on hover")
            subtext: Es.tr("Reveal when the cursor reaches the screen edge")
            checked: Config.utilities.showOnHover
            onToggled: GlobalConfig.utilities.showOnHover = checked
        }

        // Cards
        SectionHeader {
            text: Es.tr("Cards")
        }

        ToggleRow {
            first: true
            text: Es.tr("Keep awake")
            subtext: Es.tr("Show the idle inhibitor card")
            checked: Config.utilities.cards.keepAwake
            onToggled: GlobalConfig.utilities.cards.keepAwake = checked
        }

        ToggleRow {
            text: Es.tr("Screen recorder")
            subtext: Es.tr("Show the screen recorder card")
            checked: Config.utilities.cards.recorder
            onToggled: GlobalConfig.utilities.cards.recorder = checked
        }

        ToggleRow {
            last: true
            text: Es.tr("Quick toggles")
            subtext: Es.tr("Show the quick toggles card")
            checked: Config.utilities.cards.quickToggles
            onToggled: GlobalConfig.utilities.cards.quickToggles = checked
        }

        // Quick toggles
        SectionHeader {
            text: Es.tr("Quick toggles")
        }

        ToggleRow {
            first: true
            text: Es.tr("Wi-Fi")
            subtext: Es.tr("Toggle wireless networking")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("wifi")
            onToggled: root.setToggleOn("wifi", checked)
        }

        ToggleRow {
            text: Es.tr("Bluetooth")
            subtext: Es.tr("Toggle the Bluetooth adapter")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("bluetooth")
            onToggled: root.setToggleOn("bluetooth", checked)
        }

        ToggleRow {
            text: Es.tr("Microphone")
            subtext: Es.tr("Mute or unmute the default source")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("mic")
            onToggled: root.setToggleOn("mic", checked)
        }

        ToggleRow {
            text: Es.tr("Settings")
            subtext: Es.tr("Open the settings window")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("settings")
            onToggled: root.setToggleOn("settings", checked)
        }

        ToggleRow {
            text: Es.tr("Game mode")
            subtext: Es.tr("Toggle game mode")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("gameMode")
            onToggled: root.setToggleOn("gameMode", checked)
        }

        ToggleRow {
            text: Es.tr("Live wallpaper")
            subtext: Es.tr("Play or pause the live wallpaper")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("wallpaperPlaying")
            onToggled: root.setToggleOn("wallpaperPlaying", checked)
        }

        ToggleRow {
            text: Es.tr("Do not disturb")
            subtext: Es.tr("Silence notifications")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("dnd")
            onToggled: root.setToggleOn("dnd", checked)
        }

        ToggleRow {
            last: root.pluginToggles.length === 0
            text: Es.tr("VPN")
            subtext: Es.tr("Connect or disconnect the VPN")
            disabled: !Config.utilities.cards.quickToggles
            checked: root.isToggleOn("vpn")
            onToggled: root.setToggleOn("vpn", checked)
        }

        // Plugin quick toggles. Without a config entry one is on by default; writing it here
        // (enabled true or false) takes it over, so the switch below reflects and controls it.
        SectionHeader {
            visible: root.pluginToggles.length > 0
            text: Es.tr("Plugins")
        }

        Repeater {
            model: root.pluginToggles

            delegate: ToggleRow {
                required property var modelData
                required property int index

                readonly property string toggleId: modelData.properties.name ?? ""

                first: index === 0
                last: index === root.pluginToggles.length - 1
                text: modelData.properties.title ?? toggleId
                subtext: modelData.properties.description ?? ""
                disabled: !Config.utilities.cards.quickToggles
                checked: root.isToggleOn(toggleId, true)
                onToggled: root.setToggleOn(toggleId, checked)
            }
        }
    }
}
