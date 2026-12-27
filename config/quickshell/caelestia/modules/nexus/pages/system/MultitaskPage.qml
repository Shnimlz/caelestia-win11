import QtQuick
import Caelestia.Plugins
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Multitarea")

    PageColumn {
        page: root

        InfoBar {
            visible: !Hooks.hasFunction("aero.toggle")
            severity: "warning"
            title: L10n.t("El plugin Aero está apagado")
            message: L10n.t("Flip 3D, las miniaturas de Alt+Tab y minimizar dependen de él.")
            action: L10n.t("Extensiones")
            onClicked: root.nState.open("apps/plugins")
        }

        SectionHeader {
            first: true
            text: L10n.t("Ventanas")
        }

        Expander {
            readonly property string mode: HyprSettings.get("windows.mode", "normal")

            icon: "select_window"
            label: L10n.t("Modo de las ventanas")
            subtext: ({
                    normal: L10n.t("Hyprland las reparte por la pantalla sin taparse"),
                    hybrid: L10n.t("En mosaico, pero la que arrastras con Super se suelta y queda flotando"),
                    windows: L10n.t("Flotan: muévelas por la barra de título, estíralas por los bordes y llévalas a un lado para acoplarlas")
                })[mode]
            open: true

            Repeater {
                model: [{ text: L10n.t("Normal (mosaico de Hyprland)"), value: "normal" }, { text: L10n.t("Híbrido (mosaico y flotantes)"), value: "hybrid" }, { text: L10n.t("Windows (flotantes)"), value: "windows" }]

                RadioRow {
                    required property var modelData

                    text: modelData.text
                    checked: HyprSettings.get("windows.mode", "normal") === modelData.value
                    onClicked: HyprSettings.set("windows.mode", modelData.value)
                }
            }
        }

        ToggleRow {
            icon: "grid_view"
            text: L10n.t("Acoplar ventanas")
            subtext: L10n.t("Las ventanas flotantes se pegan a los bordes y entre sí al moverlas")
            checked: HyprSettings.get("windows.snap", false)
            onToggled: HyprSettings.set("windows.snap", checked)
        }
        ChoiceRow {
            icon: "view_quilt"
            label: L10n.t("Mosaico")
            subtext: L10n.t("Cómo se reparten las ventanas que no flotan")
            options: [{ text: L10n.t("En espiral (dwindle)"), value: "dwindle" }, { text: L10n.t("Principal y pila (master)"), value: "master" }]
            current: HyprSettings.get("windows.layout", "dwindle")
            onChosen: v => HyprSettings.set("windows.layout", v)
        }
        ToggleRow {
            icon: "waves"
            text: L10n.t("Ventanas gelatinosas")
            subtext: L10n.t("Las ventanas se estiran al moverlas, como en Compiz")
            checked: HyprSettings.get("windows.wobble", true)
            onToggled: HyprSettings.set("windows.wobble", checked)
        }

        SectionHeader {
            text: "Aero"
        }

        NavRow {
            icon: "view_in_ar"
            text: L10n.t("Flip 3D, sonidos y salvapantallas")
            subtext: L10n.t("Ajustes del plugin Aero")
            onClicked: {
                root.nState.selectedPluginDir = Array.from(Plugins.plugins).find(p => p.id === "shni/aero")?.dir ?? "";
                root.nState.open("apps/plugins/plugins.detalle");
            }
        }

        Expander {
            icon: "keyboard"
            label: L10n.t("Atajos de teclado")
            subtext: L10n.t("Los que definen tus archivos de Hyprland")
            open: true

            Shortcut {
                label: L10n.t("Cambiar de ventana con miniaturas")
                keys: ["Alt", "Tab"]
            }
            Shortcut {
                label: "Flip 3D"
                keys: ["Super", "Tab"]
            }
            Shortcut {
                label: L10n.t("Minimizar la ventana")
                keys: ["Super", "H"]
            }
            Shortcut {
                label: L10n.t("Restaurar la última minimizada")
                keys: ["Super", L10n.t("Mayús"), "H"]
            }
            Shortcut {
                label: L10n.t("Mostrar el escritorio")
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
