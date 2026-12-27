import QtQuick
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Tarjeta que lleva a una página y además tiene su interruptor (Wi-Fi, Luz nocturna…)
Card {
    id: root

    property bool checked
    property bool switchDisabled

    signal toggled(checked: bool)

    clickable: true

    StyledText {
        text: root.checked ? L10n.t("Activado") : L10n.t("Desactivado")
        color: root.switchDisabled ? Fluent.textDisabled : Fluent.text
    }

    StyledSwitch {
        id: toggle

        checked: root.checked
        disabled: root.switchDisabled
        onToggled: {
            root.toggled(checked);
            checked = Qt.binding(() => root.checked);
        }
    }
}
