import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Efectos visuales")

    PageColumn {
        page: root

        ToggleRow {
            icon: "blur_on"
            text: L10n.t("Efectos de transparencia")
            subtext: L10n.t("Hace algunos fondos translúcidos")
            checked: GlobalConfig.appearance.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }
        ToggleRow {
            icon: "animation"
            text: L10n.t("Animaciones de las ventanas")
            subtext: L10n.t("Abrir, cerrar, mover y cambiar de área de trabajo")
            checked: HyprSettings.get("windows.animations", true)
            onToggled: HyprSettings.set("windows.animations", checked)
        }
        ChoiceRow {
            icon: "slow_motion_video"
            label: L10n.t("Velocidad de las animaciones del shell")
            options: [{ text: L10n.t("Casi instantánea"), value: 0.1 }, { text: L10n.t("Rápida"), value: 0.6 }, { text: L10n.t("Normal"), value: 1 }, { text: L10n.t("Lenta"), value: 1.6 }]
            current: GlobalConfig.appearance.anim.durations.scale
            fallbackText: `× ${GlobalConfig.appearance.anim.durations.scale}`
            onChosen: v => GlobalConfig.appearance.anim.durations.scale = v
        }
        ChoiceRow {
            icon: "notifications"
            label: L10n.t("Cerrar las notificaciones después de")
            options: [3000, 5000, 7000, 15000, 30000, 60000].map(ms => ({ text: ms < 60000 ? L10n.t("%1 segundos").arg(ms / 1000) : L10n.t("1 minuto"), value: ms }))
            current: GlobalConfig.notifs.defaultExpireTimeout
            fallbackText: L10n.t("%1 segundos").arg(GlobalConfig.notifs.defaultExpireTimeout / 1000)
            onChosen: v => GlobalConfig.notifs.defaultExpireTimeout = v
        }
    }
}
