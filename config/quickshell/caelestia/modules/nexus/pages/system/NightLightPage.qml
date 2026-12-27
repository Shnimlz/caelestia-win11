import QtQuick
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Luz nocturna"

    PageColumn {
        page: root

        Card {
            icon: "nightlight"
            label: "Mostrar colores más cálidos ahora"
            subtext: HyprSettings.get("screen.night", false) ? "La luz nocturna está activada" : "La luz nocturna está desactivada"

            TextButton {
                type: HyprSettings.get("screen.night", false) ? TextButton.Tonal : TextButton.Filled
                text: HyprSettings.get("screen.night", false) ? "Desactivar ahora" : "Activar ahora"
                onClicked: HyprSettings.set("screen.night", !HyprSettings.get("screen.night", false))
            }
        }

        SliderRow {
            id: strength

            property real pending: HyprSettings.get("screen.strength", 0.5)

            icon: "thermostat"
            label: "Intensidad"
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
            message: "Se aplica con un sombreador de Hyprland: cada fotograma da un paso más por la gráfica, así que para jugar es mejor apagarla. En las capturas no se nota."
        }
    }
}
