pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.launcher.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var variants: ({
            tonalspot: "Equilibrado",
            vibrant: "Vibrante",
            expressive: "Expresivo",
            fidelity: "Fiel al fondo",
            content: "Contenido",
            fruitsalad: "Ensalada de frutas",
            rainbow: "Arcoíris",
            neutral: "Neutro",
            monochrome: "Monocromo"
        })
    readonly property bool dynamic: Schemes.currentScheme.startsWith("dynamic")

    title: "Colores"
    Component.onCompleted: Schemes.reload() // puede haber cambiado fuera de aquí

    PageColumn {
        page: root

        DesktopThumb {
            Layout.preferredWidth: Math.min(360, root.cappedWidth)
            Layout.preferredHeight: Layout.preferredWidth * 0.5625
            Layout.bottomMargin: 16
        }

        ChoiceRow {
            icon: "contrast"
            label: "Elige tu modo"
            subtext: "Cambia los colores de Configuración, el menú Inicio y el resto del shell"
            options: [{ text: "Oscuro", value: "dark" }, { text: "Claro", value: "light" }]
            current: Fluent.light ? "light" : "dark"
            onChosen: v => Fluent.setMode(v)
        }

        ToggleRow {
            icon: "blur_on"
            text: "Efectos de transparencia"
            subtext: "Las ventanas y superficies parecen translúcidas"
            checked: Colours.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }

        SliderRow {
            visible: Colours.transparency.enabled
            icon: "opacity"
            label: "Opacidad de los paneles"
            valueLabel: `${Math.round(value * 100)} %`
            wheelStep: 0.05
            value: GlobalConfig.appearance.transparency.base
            onMoved: v => GlobalConfig.appearance.transparency.base = Math.round(Math.max(0.3, v) * 100) / 100
        }

        SectionHeader {
            text: "Color de énfasis"
        }

        ChoiceRow {
            icon: "colorize"
            label: "Origen del color"
            subtext: root.dynamic ? "Automático: sale de tu fondo de pantalla" : "Fijo: lo pone el tema que elegiste"
            options: [{ text: "Automático", value: "dynamic" }, { text: "Manual", value: "manual" }]
            current: root.dynamic ? "dynamic" : "manual"
            onChosen: v => {
                if (v === "dynamic") {
                    Quickshell.execDetached(["caelestia", "scheme", "set", "-n", "dynamic"]);
                    Schemes.currentScheme = "dynamic default";
                } else {
                    root.nState.openSubPage("temas");
                }
            }
        }

        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight + 66
            visible: root.dynamic

            StyledText {
                x: 16
                y: 14
                text: "Cómo se saca el color del fondo"
            }

            Flow {
                id: grid

                x: 16
                y: 48
                width: parent.width - 32
                spacing: 8

                Repeater {
                    model: Object.keys(root.variants)

                    TextButton {
                        required property string modelData

                        type: TextButton.Tonal
                        isToggle: true
                        checked: Schemes.currentVariant === modelData
                        text: root.variants[modelData]
                        onClicked: {
                            Quickshell.execDetached(["caelestia", "scheme", "set", "-v", modelData]);
                            Schemes.currentVariant = modelData;
                            internalChecked = Qt.binding(() => checked);
                        }
                    }
                }
            }
        }

        // Paleta actual, como la cuadrícula de colores de Windows
        ConnectedRect {
            Layout.fillWidth: true
            implicitHeight: 126

            StyledText {
                x: 16
                y: 14
                text: "Paleta actual"
            }

            Row {
                x: 16
                y: 48
                spacing: 4

                Repeater {
                    model: ["m3primary", "m3secondary", "m3tertiary", "m3primaryContainer", "m3secondaryContainer", "m3tertiaryContainer", "m3surfaceContainerHighest", "m3error"]

                    Rectangle {
                        required property string modelData

                        width: 56
                        height: 56
                        radius: 4
                        color: Colours.palette[modelData]
                        border.width: 1
                        border.color: Fluent.controlStroke
                    }
                }
            }
        }
    }
}
