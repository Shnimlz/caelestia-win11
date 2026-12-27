import QtQuick
import qs.services
import qs.modules.nexus.controls

SliderRow {
    id: card

    property bool muted
    property string detail

    signal muteClicked

    valueLabel: Math.round(value * 100)
    subtext: [muted ? L10n.t("Silenciado") : "", detail].filter(Boolean).join(" · ")

    IconButton {
        parent: card.trailing
        type: IconButton.Text
        icon: card.muted ? "volume_off" : "volume_up"
        iconSize: 18
        onClicked: card.muteClicked()
    }
}
