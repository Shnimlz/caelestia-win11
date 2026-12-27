pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Plugins
import qs.services
import qs.modules.launcher.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    // Subpáginas que añaden los plugins (`page-extension` con `properties.subpage`)
    readonly property var extensions: Array.from(Plugins.entryPoints(EntryPointType.PageExtension)).filter(e => (e.properties.page ?? "") === "wallpaper" && (e.properties.subpage ?? "") !== "").sort((a, b) => (a.properties.order ?? 0) - (b.properties.order ?? 0)).slice(0, 4)

    title: L10n.t("Personalización")

    PageColumn {
        page: root

        Item {
            Layout.fillWidth: true
            Layout.bottomMargin: 20
            implicitHeight: preview.height

            DesktopThumb {
                id: preview

                width: Math.min(320, parent.width * 0.42)
                height: width * 0.6
            }

            StyledText {
                id: hint

                anchors.left: preview.right
                anchors.leftMargin: 24
                text: L10n.t("Selecciona un tema para aplicarlo")
                font: Fluent.font(14, Font.DemiBold)
            }

            Grid {
                anchors.left: hint.left
                anchors.right: parent.right
                anchors.top: hint.bottom
                anchors.topMargin: 14
                columns: 3
                spacing: 12

                Repeater {
                    model: ThemePicks.list

                    ThemeTile {
                        width: ((parent?.width ?? 324) - 24) / 3
                        height: Math.min(width * 0.6, ((preview?.height ?? 190) - 46) / 2)
                    }
                }
            }
        }

        NavRow {
            icon: "wallpaper"
            text: L10n.t("Fondo")
            subtext: L10n.t("Imagen de fondo del escritorio")
            onClicked: root.nState.openSubPage("fondo")
        }
        NavRow {
            icon: "palette"
            text: L10n.t("Colores")
            subtext: L10n.t("Color de énfasis, modo oscuro, efectos de transparencia")
            onClicked: root.nState.openSubPage("colores")
        }
        NavRow {
            icon: "format_paint"
            text: L10n.t("Temas")
            subtext: L10n.t("Todos los esquemas de color de Caelestia")
            onClicked: root.nState.openSubPage("temas")
        }
        NavRow {
            icon: "lock"
            text: L10n.t("Pantalla de bloqueo")
            subtext: L10n.t("Bloqueo y protector de pantalla")
            onClicked: root.nState.openSubPage("bloqueo")
        }
        NavRow {
            icon: "window"
            text: L10n.t("Inicio")
            subtext: L10n.t("Resultados, búsqueda y acciones del menú")
            onClicked: root.nState.openSubPage("panel.inicio")
        }
        NavRow {
            icon: "bottom_panel_open"
            text: L10n.t("Barra de tareas")
            subtext: L10n.t("Comportamiento, elementos y bandeja del sistema")
            onClicked: root.nState.openSubPage("panel.barra")
        }
        NavRow {
            icon: "dashboard"
            text: L10n.t("Panel superior")
            subtext: L10n.t("Reloj, música, clima y rendimiento")
            onClicked: root.nState.openSubPage("panel.dashboard")
        }
        NavRow {
            icon: "dock_to_left"
            text: L10n.t("Barra lateral")
            subtext: L10n.t("Centro de notificaciones")
            onClicked: root.nState.openSubPage("panel.lateral")
        }
        NavRow {
            icon: "toggle_on"
            text: L10n.t("Configuración rápida")
            subtext: L10n.t("Tarjetas y botones rápidos")
            onClicked: root.nState.openSubPage("panel.utilidades")
        }
        NavRow {
            icon: "volume_up"
            text: L10n.t("Indicadores en pantalla")
            subtext: L10n.t("Lo que aparece al cambiar el volumen o el brillo")
            onClicked: root.nState.openSubPage("panel.osd")
        }
        NavRow {
            icon: "text_fields"
            text: L10n.t("Fuentes")
            subtext: L10n.t("Tipografía del shell y fuentes instaladas")
            onClicked: root.nState.openSubPage("fuentes")
        }

        Repeater {
            model: root.extensions

            NavRow {
                required property var modelData
                required property int index

                icon: modelData.properties.subpageIcon ?? "extension"
                text: modelData.properties.subpageTitle ?? L10n.t("Extensión")
                subtext: L10n.t("Añadido por un plugin")
                onClicked: root.nState.openSubPage(`ext.${index}`)
            }
        }

        PluginPageExtensions {
            Layout.fillWidth: true
            page: "wallpaper"
        }
    }
}
