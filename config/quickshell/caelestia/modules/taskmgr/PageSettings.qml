import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Pagina {
    id: root

    required property var win

    title: L10n.t("Configuración")

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col

            x: 18
            y: 16
            width: Math.min(760, parent.width - 36)
            spacing: 4

            ChoiceRow {
                icon: "home"
                label: L10n.t("Página de inicio predeterminada")
                subtext: L10n.t("Elige la página que se muestra al abrir el Administrador de tareas")
                options: root.win.pages.filter(p => p.id !== "settings").map(p => ({ text: p.name, value: p.id }))
                current: root.win.prefs.startPage ?? "processes"
                onChosen: v => root.win.setPref("startPage", v)
            }
            ChoiceRow {
                icon: "speed"
                label: L10n.t("Velocidad de actualización en tiempo real")
                subtext: L10n.t("Elige cada cuánto se actualizan los datos")
                options: [{ text: L10n.t("Alta"), value: "alta" }, { text: L10n.t("Normal"), value: "normal" }, { text: L10n.t("Baja"), value: "baja" }, { text: L10n.t("Pausada"), value: "pausa" }]
                current: Medidor.speed
                onChosen: v => root.win.setPref("speed", v)
            }

            SectionHeader {
                text: L10n.t("Administración de ventanas")
            }
            ToggleRow {
                icon: "keep"
                text: L10n.t("Siempre visible")
                subtext: L10n.t("Mantiene esta ventana encima de las demás")
                checked: !!root.win.prefs.onTop
                onToggled: root.win.setPref("onTop", checked)
            }
            ToggleRow {
                icon: "minimize"
                text: L10n.t("Minimizar al usar")
                subtext: L10n.t("Se minimiza al elegir «Cambiar a»")
                checked: !!root.win.prefs.minimizeOnUse
                onToggled: root.win.setPref("minimizeOnUse", checked)
            }

            SectionHeader {
                text: L10n.t("Otras opciones")
            }
            ToggleRow {
                icon: "eco"
                text: L10n.t("Preguntar antes de aplicar el modo de eficiencia")
                checked: !root.win.prefs.noAskEco
                onToggled: root.win.setPref("noAskEco", !checked)
            }
            ToggleRow {
                icon: "account_tree"
                text: L10n.t("Agrupar los procesos por tipo")
                checked: root.win.prefs.group !== false
                onToggled: root.win.setPref("group", checked)
            }
            RowButton {
                icon: "restart_alt"
                text: L10n.t("Restablecer columnas y tamaños")
                subtext: L10n.t("Vuelve a la vista original de todas las tablas")
                trailingIcon: ""
                onClicked: root.win.resetViews()
            }
        }
    }
}
