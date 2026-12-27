pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Detalle de una fuente: vista previa con tu texto, estilos, uso y desinstalación
PageBase {
    id: root

    readonly property var f: Fuentes.current
    property string sample: ""
    property int size: 28
    readonly property var weights: ({ thin: 100, hairline: 100, extralight: 200, ultralight: 200, light: 300, regular: 400, book: 400, normal: 400, medium: 500, semibold: 600, demibold: 600, demi: 600, bold: 700, extrabold: 800, ultrabold: 800, black: 900, heavy: 900 })

    function weightOf(style: string): int {
        const s = style.toLowerCase().replace(/[\s-]/g, "");
        const k = Object.keys(weights).sort((a, b) => b.length - a.length).find(k => s.includes(k));
        return k ? weights[k] : 400;
    }

    function use(): void {
        const font = GlobalConfig.appearance.font;
        for (const role of ["body", "label", "title", "headline"])
            font[role].family = f.n;
    }

    title: f?.n ?? L10n.t("Fuente")

    Connections {
        function onRemoved(): void {
            root.nState.closeSubPage();
        }

        target: Fuentes
    }

    PageColumn {
        page: root

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            StyledTextField {
                Layout.fillWidth: true
                placeholderText: L10n.t("Escribe aquí para ver una vista previa")
                onTextEdited: root.sample = text
            }
            StyledText {
                Layout.leftMargin: 16
                text: `${root.size} px`
            }
            StyledSlider {
                Layout.preferredWidth: 180
                value: (root.size - 8) / 88
                onInteraction: v => root.size = Math.round(8 + v * 88)
            }
        }

        Repeater {
            model: root.f?.e.length ? root.f.e : ["Regular"]

            ConnectedRect {
                id: face

                required property string modelData

                Layout.fillWidth: true
                implicitHeight: text.implicitHeight + 52
                clip: true

                StyledText {
                    x: 16
                    y: 10
                    text: face.modelData
                    color: Fluent.text2
                    font: Fluent.font(12)
                }
                Text {
                    id: text

                    x: 16
                    y: 34
                    width: parent.width - 32
                    text: root.sample || L10n.t("El veloz murciélago hindú comía feliz cardillo y kiwi. 0123456789")
                    color: Fluent.text
                    font.family: root.f?.n ?? ""
                    font.styleName: face.modelData
                    font.weight: root.weightOf(face.modelData)
                    font.italic: /italic|oblique/i.test(face.modelData)
                    font.pixelSize: root.size
                    renderType: Text.NativeRendering
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }
        }

        SectionHeader {
            text: L10n.t("Metadatos")
        }
        InfoRow {
            label: L10n.t("Tipo")
            value: [root.f?.var ? L10n.t("variable") : L10n.t("estática"), root.f?.mono ? L10n.t("de ancho fijo") : ""].filter(x => x).join(", ")
        }
        InfoRow {
            label: L10n.t("Archivos")
            value: (root.f?.a ?? []).slice(0, 8).map(a => a.replace(Quickshell.env("HOME"), "~")).join("\n") + ((root.f?.a.length ?? 0) > 8 ? "\n…" : "")
        }

        SectionHeader {
            text: L10n.t("Opciones")
        }
        Card {
            icon: "text_fields"
            label: L10n.t("Usar en los paneles del shell")
            subtext: GlobalConfig.appearance.font.body.family === root.f?.n ? L10n.t("Es la que se usa ahora") : L10n.t("Ahora se usa %1").arg(GlobalConfig.appearance.font.body.family)

            TextButton {
                text: L10n.t("Usar esta fuente")
                disabled: GlobalConfig.appearance.font.body.family === root.f?.n
                onClicked: root.use()
            }
        }
        Card {
            icon: "delete"
            label: L10n.t("Desinstalar")
            subtext: root.f?.mia ? L10n.t("Borra sus archivos de tu carpeta de fuentes") : L10n.t("La instaló un paquete del sistema: se quita desde Aplicaciones o con pacman")

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Desinstalar")
                disabled: !root.f?.mia
                onClicked: ask.open = true
            }
        }
    }

    ContentDialog {
        id: ask

        title: L10n.t("¿Desinstalar %1?").arg(root.f?.n ?? "")
        message: L10n.t("Se borrarán sus %1 archivos. Los programas que la usen pasarán a otra parecida.").arg(root.f?.a.length ?? 0)
        acceptLabel: L10n.t("Desinstalar")
        cancelLabel: L10n.t("Cancelar")
        accentCancel: true
        onAccepted: Fuentes.remove(root.f)
    }
}
