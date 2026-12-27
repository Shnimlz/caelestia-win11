import QtQuick
import Caelestia.Config
import Caelestia.Plugins
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var aero: Array.from(Plugins.plugins).find(p => p.id === "shni/aero" && p.enabled) ?? null
    property var values: ({})

    function read(): void {
        values = aero?.settings?.flatValues() ?? {};
    }

    function put(key: string, value: var): void {
        aero.settings.setValue(key, value);
        read();
    }

    onAeroChanged: read()
    Component.onCompleted: read()

    title: L10n.t("Pantalla de bloqueo")

    PageColumn {
        page: root

        ToggleRow {
            icon: "wallpaper"
            text: L10n.t("Mostrar tu fondo en la pantalla de bloqueo")
            subtext: L10n.t("Apagado: se ve el escritorio desenfocado")
            checked: GlobalConfig.lock.useWallpaper
            onToggled: GlobalConfig.lock.useWallpaper = checked
        }
        ToggleRow {
            icon: "notifications_off"
            text: L10n.t("Ocultar las notificaciones")
            subtext: L10n.t("Nadie las leerá con el equipo bloqueado")
            checked: GlobalConfig.lock.hideNotifs
            onToggled: GlobalConfig.lock.hideNotifs = checked
        }
        ToggleRow {
            icon: "power_settings_new"
            text: L10n.t("Mostrar los botones de apagado")
            checked: GlobalConfig.lock.enableSessionControls
            onToggled: GlobalConfig.lock.enableSessionControls = checked
        }

        SectionHeader {
            visible: root.aero !== null
            text: L10n.t("Protector de pantalla")
        }

        ChoiceRow {
            visible: root.aero !== null
            icon: "animation"
            label: L10n.t("Protector de pantalla")
            subtext: L10n.t("Los clásicos de Windows, vueltos a hacer con sombreadores")
            options: [{ text: L10n.t("Al azar"), value: "random" }, { text: L10n.t("Tuberías 3D"), value: "pipes" }, { text: "Mystify", value: "mystify" }, { text: L10n.t("Campo de estrellas"), value: "stars" }, { text: L10n.t("Burbujas"), value: "bubbles" }]
            current: root.values.saver
            onChosen: v => root.put("saver", v)
        }
        StepperRow {
            visible: root.aero !== null
            icon: "timer"
            label: L10n.t("Esperar")
            subtext: L10n.t("Minutos sin actividad antes de que aparezca (0 = nunca)")
            from: 0
            to: 60
            value: root.values.saverMinutes ?? 0
            onMoved: v => root.put("saverMinutes", v)
        }
        Card {
            visible: root.aero !== null
            icon: "play_circle"
            label: L10n.t("Vista previa")
            subtext: L10n.t("Se cierra con cualquier tecla o al mover el mouse")

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Probar")
                onClicked: Hooks.call("aero.saver", [root.values.saver])
            }
        }

        SectionHeader {
            text: L10n.t("Relacionado")
        }

        NavRow {
            icon: "power_settings_new"
            text: L10n.t("Tiempos de espera")
            subtext: L10n.t("Cuándo se bloquea y cuándo se apaga la pantalla")
            onClicked: root.nState.open("system/energia")
        }
    }
}
