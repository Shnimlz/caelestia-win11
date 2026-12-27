import QtQuick
import Quickshell
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property int now: HyprSettings.get("cursor.size", Number(Quickshell.env("XCURSOR_SIZE")) || 24)
    readonly property string theme: HyprSettings.get("cursor.theme", Quickshell.env("XCURSOR_THEME") || "")

    title: "Puntero del mouse"

    Datos {
        id: data

        cmd: "cursores"
    }

    PageColumn {
        page: root

        StepperRow {
            icon: "zoom_in"
            label: "Tamaño"
            subtext: "En píxeles. Las aplicaciones ya abiertas pueden tardar en enterarse."
            from: 16
            to: 96
            stepSize: 4
            value: root.now
            onMoved: v => HyprSettings.set("cursor", { size: v, theme: root.theme })
        }
        ChoiceRow {
            icon: "arrow_selector_tool"
            label: "Estilo del puntero"
            subtext: "Los temas de cursor instalados"
            options: (data.value ?? []).map(t => ({ text: t, value: t }))
            current: root.theme
            fallbackText: root.theme || "El del sistema"
            onChosen: v => HyprSettings.set("cursor", { size: root.now, theme: v })
        }
    }
}
