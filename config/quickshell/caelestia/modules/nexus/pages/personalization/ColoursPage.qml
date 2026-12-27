pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.Scheme
import qs.services
import qs.modules.launcher.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var variants: ({
            tonalspot: L10n.t("Equilibrado"),
            vibrant: L10n.t("Vibrante"),
            expressive: L10n.t("Expresivo"),
            fidelity: L10n.t("Fiel al fondo"),
            content: L10n.t("Contenido"),
            fruitsalad: L10n.t("Ensalada de frutas"),
            rainbow: L10n.t("Arcoíris"),
            neutral: L10n.t("Neutro"),
            monochrome: L10n.t("Monocromo")
        })
    readonly property bool dynamic: Colours.scheme === "dynamic"

    readonly property var flavours: [...([...Colours.schemes].find(s => s.name === "dynamic")?.flavours ?? [])]

    title: L10n.t("Colores")

    PageColumn {
        page: root

        DesktopThumb {
            Layout.preferredWidth: Math.min(360, root.cappedWidth)
            Layout.preferredHeight: Layout.preferredWidth * 0.5625
            Layout.bottomMargin: 16
        }

        ChoiceRow {
            icon: "contrast"
            label: L10n.t("Elige tu modo")
            subtext: L10n.t("Cambia los colores de Configuración, el menú Inicio y el resto del shell")
            options: [{ text: L10n.t("Oscuro"), value: "dark" }, { text: L10n.t("Claro"), value: "light" }]
            current: Fluent.light ? "light" : "dark"
            onChosen: v => Fluent.setMode(v)
        }

        ToggleRow {
            icon: "blur_on"
            text: L10n.t("Efectos de transparencia")
            subtext: L10n.t("Las ventanas y superficies parecen translúcidas")
            checked: GlobalConfig.appearance.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }

        SliderRow {
            visible: GlobalConfig.appearance.transparency.enabled
            icon: "opacity"
            label: L10n.t("Opacidad de los paneles")
            valueLabel: `${Math.round(value * 100)} %`
            wheelStep: 0.05
            value: GlobalConfig.appearance.transparency.base
            onMoved: v => GlobalConfig.appearance.transparency.base = Math.round(Math.max(0.3, v) * 100) / 100
        }

        SectionHeader {
            text: L10n.t("Color de énfasis")
        }

        ChoiceRow {
            icon: "colorize"
            label: L10n.t("Origen del color")
            subtext: root.dynamic ? L10n.t("Automático: sale de tu fondo de pantalla") : L10n.t("Fijo: lo pone el tema que elegiste")
            options: [{ text: L10n.t("Automático"), value: "dynamic" }, { text: L10n.t("Manual"), value: "manual" }]
            current: root.dynamic ? "dynamic" : "manual"
            onChosen: v => {
                if (v === "dynamic") {
                    Colours.setScheme("dynamic", root.flavours[0]?.flavour ?? "tonalspot");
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
                text: L10n.t("Cómo se saca el color del fondo")
            }

            Flow {
                id: grid

                x: 16
                y: 48
                width: parent.width - 32
                spacing: 8

                Repeater {
                    model: root.flavours.map(f => f.flavour)

                    TextButton {
                        required property string modelData

                        type: TextButton.Tonal
                        isToggle: true
                        checked: Colours.flavour === modelData
                        text: root.variants[modelData] ?? modelData
                        onClicked: {
                            Colours.setFlavour(modelData);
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
                text: L10n.t("Paleta actual")
            }

            Row {
                x: 16
                y: 48
                spacing: 4

                Repeater {
                    model: ["primary", "secondary", "tertiary", "primaryContainer", "secondaryContainer", "tertiaryContainer", "surfaceContainerHighest", "error"]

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
