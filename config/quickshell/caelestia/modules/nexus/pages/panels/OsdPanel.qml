pragma ComponentBehavior: Bound

import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: Es.tr("OSD")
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
            subtext: Es.tr("Show the on-screen display panel")
            checked: Config.osd.enabled
            onToggled: GlobalConfig.osd.enabled = checked
        }

        ToggleRow {
            text: Es.tr("Show on hover")
            subtext: Es.tr("Reveal when the cursor reaches the screen edge")
            checked: Config.osd.showOnHover
            onToggled: GlobalConfig.osd.showOnHover = checked
        }

        StepperRow {
            last: true
            label: Es.tr("Hide delay")
            subtext: Es.tr("Time before the OSD closes (ms)")
            value: Config.osd.hideDelay
            from: 500
            to: 5000
            stepSize: 100
            onMoved: v => GlobalConfig.osd.hideDelay = v
        }

        // Sliders
        SectionHeader {
            text: Es.tr("Sliders")
        }

        ToggleRow {
            first: true
            text: Es.tr("Brightness")
            subtext: Es.tr("Show the screen brightness slider")
            checked: Config.osd.enableBrightness
            onToggled: GlobalConfig.osd.enableBrightness = checked
        }

        ToggleRow {
            last: true
            text: Es.tr("Microphone")
            subtext: Es.tr("Show the microphone input slider")
            checked: Config.osd.enableMicrophone
            onToggled: GlobalConfig.osd.enableMicrophone = checked
        }
    }
}
