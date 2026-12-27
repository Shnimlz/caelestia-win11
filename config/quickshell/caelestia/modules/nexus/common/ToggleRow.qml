import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Fila con interruptor y su estado en texto, como en Windows. Toda la fila responde al clic.
Card {
    id: root

    // Alias al interruptor de verdad: así pulsar no rompe el enlace que puso la página
    property alias checked: toggle.checked
    property string text
    property font font
    property int horizontalPadding
    property int verticalPadding
    property int cLayer
    readonly property alias bg: root

    signal toggled

    label: text
    clickable: true
    chevron: false
    onClicked: {
        toggle.toggle();
        toggled();
    }

    StyledText {
        text: root.checked ? L10n.t("Activado") : L10n.t("Desactivado")
        color: root.disabled || !root.enabled ? Fluent.textDisabled : Fluent.text
    }

    StyledSwitch {
        id: toggle

        Layout.leftMargin: 4
        disabled: root.disabled || !root.enabled
        onToggled: root.toggled()
    }
}
