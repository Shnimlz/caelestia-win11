import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Card {
    id: root

    property string valueLabel
    property real value
    property real sliderWidth: 240
    property real wheelStep: GlobalConfig.services.audioIncrement

    signal moved(value: real)

    StyledText {
        Layout.preferredWidth: 44
        text: root.valueLabel
        horizontalAlignment: Text.AlignRight
    }

    CustomMouseArea {
        function onWheel(event: WheelEvent): void {
            if (event.angleDelta.y > 0)
                root.moved(Math.min(1, root.value + root.wheelStep));
            else if (event.angleDelta.y < 0)
                root.moved(Math.max(0, root.value - root.wheelStep));
        }

        Layout.preferredWidth: Math.min(root.sliderWidth, root.width * 0.42)
        implicitHeight: 32

        StyledSlider {
            anchors.fill: parent
            value: root.value
            enabled: root.enabled
            onInteraction: v => root.moved(v)
        }
    }
}
