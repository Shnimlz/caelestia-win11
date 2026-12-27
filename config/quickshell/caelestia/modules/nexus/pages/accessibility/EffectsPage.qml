import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Efectos visuales"

    PageColumn {
        page: root

        ToggleRow {
            icon: "blur_on"
            text: "Efectos de transparencia"
            subtext: "Hace algunos fondos translúcidos"
            checked: GlobalConfig.appearance.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }
        ToggleRow {
            icon: "animation"
            text: "Animaciones de las ventanas"
            subtext: "Abrir, cerrar, mover y cambiar de área de trabajo"
            checked: HyprSettings.get("windows.animations", true)
            onToggled: HyprSettings.set("windows.animations", checked)
        }
        ChoiceRow {
            icon: "slow_motion_video"
            label: "Velocidad de las animaciones del shell"
            options: [{ text: "Casi instantánea", value: 0.1 }, { text: "Rápida", value: 0.6 }, { text: "Normal", value: 1 }, { text: "Lenta", value: 1.6 }]
            current: GlobalConfig.appearance.anim.durations.scale
            fallbackText: `× ${GlobalConfig.appearance.anim.durations.scale}`
            onChosen: v => GlobalConfig.appearance.anim.durations.scale = v
        }
        ChoiceRow {
            icon: "notifications"
            label: "Cerrar las notificaciones después de"
            options: [3000, 5000, 7000, 15000, 30000, 60000].map(ms => ({ text: ms < 60000 ? `${ms / 1000} segundos` : "1 minuto", value: ms }))
            current: GlobalConfig.notifs.defaultExpireTimeout
            fallbackText: `${GlobalConfig.notifs.defaultExpireTimeout / 1000} segundos`
            onChosen: v => GlobalConfig.notifs.defaultExpireTimeout = v
        }
    }
}
