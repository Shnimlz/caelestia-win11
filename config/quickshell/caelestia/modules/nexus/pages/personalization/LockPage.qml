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

    title: "Pantalla de bloqueo"

    PageColumn {
        page: root

        ToggleRow {
            icon: "wallpaper"
            text: "Mostrar tu fondo en la pantalla de bloqueo"
            subtext: "Apagado: se ve el escritorio desenfocado"
            checked: GlobalConfig.lock.useWallpaper
            onToggled: GlobalConfig.lock.useWallpaper = checked
        }
        ToggleRow {
            icon: "notifications_off"
            text: "Ocultar las notificaciones"
            subtext: "Nadie las leerá con el equipo bloqueado"
            checked: GlobalConfig.lock.hideNotifs
            onToggled: GlobalConfig.lock.hideNotifs = checked
        }
        ToggleRow {
            icon: "power_settings_new"
            text: "Mostrar los botones de apagado"
            checked: GlobalConfig.lock.enableSessionControls
            onToggled: GlobalConfig.lock.enableSessionControls = checked
        }

        SectionHeader {
            visible: root.aero !== null
            text: "Protector de pantalla"
        }

        ChoiceRow {
            visible: root.aero !== null
            icon: "animation"
            label: "Protector de pantalla"
            subtext: "Los clásicos de Windows, vueltos a hacer con sombreadores"
            options: [{ text: "Al azar", value: "random" }, { text: "Tuberías 3D", value: "pipes" }, { text: "Mystify", value: "mystify" }, { text: "Campo de estrellas", value: "stars" }, { text: "Burbujas", value: "bubbles" }]
            current: root.values.saver
            onChosen: v => root.put("saver", v)
        }
        StepperRow {
            visible: root.aero !== null
            icon: "timer"
            label: "Esperar"
            subtext: "Minutos sin actividad antes de que aparezca (0 = nunca)"
            from: 0
            to: 60
            value: root.values.saverMinutes ?? 0
            onMoved: v => root.put("saverMinutes", v)
        }
        Card {
            visible: root.aero !== null
            icon: "play_circle"
            label: "Vista previa"
            subtext: "Se cierra con cualquier tecla o al mover el mouse"

            TextButton {
                type: TextButton.Tonal
                text: "Probar"
                onClicked: Hooks.call("aero.saver", [root.values.saver])
            }
        }

        SectionHeader {
            text: "Relacionado"
        }

        NavRow {
            icon: "power_settings_new"
            text: "Tiempos de espera"
            subtext: "Cuándo se bloquea y cuándo se apaga la pantalla"
            onClicked: root.nState.open("system/energia")
        }
    }
}
