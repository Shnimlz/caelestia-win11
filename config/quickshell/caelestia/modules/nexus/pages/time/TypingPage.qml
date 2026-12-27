import QtQuick
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Escritura"

    PageColumn {
        page: root

        ChoiceRow {
            icon: "keyboard"
            label: "Distribución del teclado"
            subtext: `En uso: ${Hypr.kbLayoutFull}`
            options: [{ text: "Español (Latinoamérica)", value: "latam" }, { text: "Español (España)", value: "es" }, { text: "Inglés (EE. UU.)", value: "us" }, { text: "Inglés (Reino Unido)", value: "gb" }, { text: "Portugués (Brasil)", value: "br" }, { text: "Francés", value: "fr" }, { text: "Alemán", value: "de" }, { text: "Italiano", value: "it" }]
            current: HyprSettings.get("input.layout", Hypr.defaultKbLayout)
            fallbackText: Hypr.defaultKbLayout
            onChosen: v => HyprSettings.set("input.layout", v)
        }
        ToggleRow {
            icon: "pin"
            text: "Activar Bloq Num al iniciar"
            checked: HyprSettings.get("input.numlock", Hypr.numLock)
            onToggled: HyprSettings.set("input.numlock", checked)
        }

        SectionHeader {
            text: "Repetición de teclas"
        }

        StepperRow {
            icon: "hourglass_top"
            label: "Espera antes de repetir"
            subtext: "Milisegundos con la tecla pulsada"
            from: 100
            to: 1000
            stepSize: 50
            value: HyprSettings.get("input.repeatDelay", 250)
            onMoved: v => HyprSettings.set("input.repeatDelay", v)
        }
        StepperRow {
            icon: "keyboard_double_arrow_right"
            label: "Velocidad de repetición"
            subtext: "Letras por segundo"
            from: 5
            to: 100
            stepSize: 5
            value: HyprSettings.get("input.repeatRate", 35)
            onMoved: v => HyprSettings.set("input.repeatRate", v)
        }
        TextFieldRow {
            icon: "edit"
            label: "Prueba aquí"
            subtext: "Mantén una letra pulsada para notar el cambio"
            placeholderText: "Escribe algo"
        }
    }
}
