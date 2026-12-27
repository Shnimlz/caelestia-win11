import Caelestia.Plugins
import qs.services

SettingsObject {
    property bool lamp: true
    property bool flipHidesWindows: true
    property bool sounds: true
    property real volume: 0.45
    property bool welcome: true
    property int saverMinutes: 2
    property string saver: "random"

    SettingMeta on lamp {
        label: L10n.t("Lámpara mágica")
        description: L10n.t("Minimizar deforma la ventana hacia su icono. Apagado: se encoge y desvanece, como en Windows 7.")
        icon: "animation"
        inputType: SettingMeta.Switch
    }

    SettingMeta on flipHidesWindows {
        label: L10n.t("Flip 3D sobre el escritorio")
        description: L10n.t("Oculta las ventanas reales mientras giras la pila, para que se vea tu fondo.")
        icon: "view_in_ar"
        inputType: SettingMeta.Switch
    }

    SettingMeta on sounds {
        label: L10n.t("Sonidos")
        description: L10n.t("Bienvenida, minimizar y restaurar.")
        icon: "music_note"
        inputType: SettingMeta.Switch
    }

    SettingMeta on volume {
        label: L10n.t("Volumen de los sonidos")
        icon: "volume_up"
        inputType: SettingMeta.Slider
        min: 0
        max: 1
        step: 0.05
    }

    SettingMeta on welcome {
        label: L10n.t("Pantalla de bienvenida")
        description: L10n.t("Una vez por inicio de sesión. Cualquier tecla o clic la salta.")
        icon: "waving_hand"
        inputType: SettingMeta.Switch
    }

    SettingMeta on saverMinutes {
        label: L10n.t("Salvapantallas (minutos)")
        description: L10n.t("Minutos sin actividad. 0 lo desactiva. El bloqueo de Caelestia salta a los 3.")
        icon: "timer"
        inputType: SettingMeta.SpinBox
        min: 0
        max: 60
        step: 1
    }

    SettingMeta on saver {
        label: L10n.t("Cuál salvapantallas")
        description: L10n.t("random elige uno distinto cada vez.")
        icon: "blur_on"
        inputType: SettingMeta.Dropdown
        options: ["random", "pipes", "mystify", "stars", "bubbles"]
    }
}
