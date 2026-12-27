import QtQuick
import Caelestia.Plugins
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Multitarea"

    PageColumn {
        page: root

        InfoBar {
            visible: !Hooks.hasFunction("aero.toggle")
            severity: "warning"
            title: "El plugin Aero está apagado"
            message: "Flip 3D, las miniaturas de Alt+Tab y minimizar dependen de él."
            action: "Extensiones"
            onClicked: root.nState.open("apps/plugins")
        }

        SectionHeader {
            first: true
            text: "Ventanas"
        }

        ToggleRow {
            icon: "grid_view"
            text: "Acoplar ventanas"
            subtext: "Las ventanas flotantes se pegan a los bordes y entre sí al moverlas"
            checked: HyprSettings.get("windows.snap", false)
            onToggled: HyprSettings.set("windows.snap", checked)
        }
        ChoiceRow {
            icon: "view_quilt"
            label: "Mosaico"
            subtext: "Cómo se reparten las ventanas que no flotan"
            options: [{ text: "En espiral (dwindle)", value: "dwindle" }, { text: "Principal y pila (master)", value: "master" }]
            current: HyprSettings.get("windows.layout", "dwindle")
            onChosen: v => HyprSettings.set("windows.layout", v)
        }
        ToggleRow {
            icon: "waves"
            text: "Ventanas gelatinosas"
            subtext: "Las ventanas se estiran al moverlas, como en Compiz"
            checked: HyprSettings.get("windows.wobble", true)
            onToggled: HyprSettings.set("windows.wobble", checked)
        }

        SectionHeader {
            text: "Aero"
        }

        NavRow {
            icon: "view_in_ar"
            text: "Flip 3D, sonidos y salvapantallas"
            subtext: "Ajustes del plugin Aero"
            onClicked: {
                root.nState.selectedPluginDir = Array.from(Plugins.plugins).find(p => p.id === "shni/aero")?.dir ?? "";
                root.nState.open("apps/plugins/plugins.detalle");
            }
        }

        Expander {
            icon: "keyboard"
            label: "Atajos de teclado"
            subtext: "Los que definen tus archivos de Hyprland"
            open: true

            Shortcut {
                label: "Cambiar de ventana con miniaturas"
                keys: ["Alt", "Tab"]
            }
            Shortcut {
                label: "Flip 3D"
                keys: ["Super", "Tab"]
            }
            Shortcut {
                label: "Minimizar la ventana"
                keys: ["Super", "H"]
            }
            Shortcut {
                label: "Restaurar la última minimizada"
                keys: ["Super", "Mayús", "H"]
            }
            Shortcut {
                label: "Mostrar el escritorio"
                keys: ["Super", "Alt", "D"]
            }
        }
    }

    component Shortcut: Card {
        id: row

        property list<string> keys

        inner: true

        Repeater {
            model: row.keys

            Rectangle {
                id: cap

                required property string modelData

                implicitWidth: Math.max(28, key.implicitWidth + 16)
                implicitHeight: 26
                radius: 4
                color: Fluent.control
                border.width: 1
                border.color: Fluent.controlEdge

                StyledText {
                    id: key

                    anchors.centerIn: parent
                    text: cap.modelData
                    font: Fluent.font(12)
                }
            }
        }
    }
}
