import QtQuick
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Luz nocturna")

    PageColumn {
        page: root

        Card {
            icon: "nightlight"
            label: L10n.t("Mostrar colores más cálidos ahora")
            subtext: HyprSettings.get("screen.night", false) ? L10n.t("La luz nocturna está activada") : L10n.t("La luz nocturna está desactivada")

            TextButton {
                type: HyprSettings.get("screen.night", false) ? TextButton.Tonal : TextButton.Filled
                text: HyprSettings.get("screen.night", false) ? L10n.t("Desactivar ahora") : L10n.t("Activar ahora")
                onClicked: HyprSettings.set("screen.night", !HyprSettings.get("screen.night", false))
            }
        }

        SliderRow {
            id: strength

            property real pending: HyprSettings.get("screen.strength", 0.5)

            icon: "thermostat"
            label: L10n.t("Intensidad")
            valueLabel: `${Math.round(value * 100)} %`
            wheelStep: 0.05
            value: pending
            onMoved: v => {
                pending = v;
                apply.restart();
            }

            Timer {
                id: apply

                interval: 120
                onTriggered: HyprSettings.set("screen.strength", Math.round(strength.pending * 100) / 100)
            }
        }

        InfoBar {
            message: L10n.t("Se aplica con un sombreador de Hyprland: cada fotograma da un paso más por la gráfica, así que para jugar es mejor apagarla. En las capturas no se nota.")
        }
    }
}
