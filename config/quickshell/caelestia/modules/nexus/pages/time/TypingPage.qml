import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Escritura")

    PageColumn {
        page: root

        ChoiceRow {
            icon: "keyboard"
            label: L10n.t("Distribución del teclado")
            subtext: L10n.t("En uso: %1").arg(Hypr.kbLayoutFull)
            options: [{ text: L10n.t("Español (Latinoamérica)"), value: "latam" }, { text: L10n.t("Español (España)"), value: "es" }, { text: L10n.t("Inglés (EE. UU.)"), value: "us" }, { text: L10n.t("Inglés (Reino Unido)"), value: "gb" }, { text: L10n.t("Portugués (Brasil)"), value: "br" }, { text: L10n.t("Francés"), value: "fr" }, { text: L10n.t("Alemán"), value: "de" }, { text: L10n.t("Italiano"), value: "it" }]
            current: HyprSettings.get("input.layout", Hypr.defaultKbLayout)
            fallbackText: Hypr.defaultKbLayout
            onChosen: v => HyprSettings.set("input.layout", v)
        }
        ToggleRow {
            icon: "pin"
            text: L10n.t("Activar Bloq Num al iniciar")
            checked: HyprSettings.get("input.numlock", Hypr.numLock)
            onToggled: HyprSettings.set("input.numlock", checked)
        }

        SectionHeader {
            text: L10n.t("Teclas")
        }

        InputActions {
            Layout.fillWidth: true
        }

        SectionHeader {
            text: L10n.t("Repetición de teclas")
        }

        StepperRow {
            icon: "hourglass_top"
            label: L10n.t("Espera antes de repetir")
            subtext: L10n.t("Milisegundos con la tecla pulsada")
            from: 100
            to: 1000
            stepSize: 50
            value: HyprSettings.get("input.repeatDelay", 250)
            onMoved: v => HyprSettings.set("input.repeatDelay", v)
        }
        StepperRow {
            icon: "keyboard_double_arrow_right"
            label: L10n.t("Velocidad de repetición")
            subtext: L10n.t("Letras por segundo")
            from: 5
            to: 100
            stepSize: 5
            value: HyprSettings.get("input.repeatRate", 35)
            onMoved: v => HyprSettings.set("input.repeatRate", v)
        }
        TextFieldRow {
            icon: "edit"
            label: L10n.t("Prueba aquí")
            subtext: L10n.t("Mantén una letra pulsada para notar el cambio")
            placeholderText: L10n.t("Escribe algo")
        }
    }
}
