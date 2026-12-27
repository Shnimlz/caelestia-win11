pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.State
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var battery: UPower.displayDevice?.isLaptopBattery ? UPower.displayDevice : null

    // Las esperas de Caelestia son una lista de acciones; aquí se buscan por lo que hacen
    readonly property var times: [30, 60, 120, 180, 300, 600, 900, 1200, 1800, 2700, 3600, 7200, 10800, 0]

    function find(word: string): var {
        return GlobalConfig.general.idle.timeouts.values.find(t => JSON.stringify(t.idleAction ?? "").includes(word)) ?? null;
    }

    function label(s: int): string {
        return s === 0 ? L10n.t("Nunca") : s < 60 ? L10n.t("%1 segundos").arg(s) : s < 3600 ? s === 60 ? L10n.t("1 minuto") : L10n.t("%1 minutos").arg(s / 60) : s === 3600 ? L10n.t("1 hora") : L10n.t("%1 horas").arg(s / 3600);
    }

    title: L10n.t("Energía")

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 12
            visible: root.battery !== null
            title: root.battery ? L10n.t("Batería: %1 %").arg(Math.round(root.battery.percentage * 100)) : ""
            message: root.battery?.state === UPowerDeviceState.Charging ? L10n.t("Cargando") : L10n.t("Con batería")
        }

        ChoiceRow {
            icon: "speed"
            label: L10n.t("Modo de energía")
            subtext: L10n.t("Optimiza tu dispositivo según el consumo y el rendimiento")
            options: [{ text: L10n.t("Mejor eficiencia energética"), value: PowerProfile.PowerSaver }, { text: L10n.t("Equilibrado"), value: PowerProfile.Balanced }].concat(PowerProfiles.hasPerformanceProfile ? [{ text: L10n.t("Mejor rendimiento"), value: PowerProfile.Performance }] : [])
            current: PowerProfiles.profile
            onChosen: v => PowerProfiles.profile = v
        }

        SectionHeader {
            text: L10n.t("Tiempos de espera de pantalla, suspensión y bloqueo")
        }

        IdleRow {
            icon: "lock"
            label: L10n.t("Bloquear la sesión después de")
            entry: root.find("lock")
        }
        IdleRow {
            icon: "desktop_access_disabled"
            label: L10n.t("Apagar la pantalla después de")
            entry: root.find("dpms")
        }
        IdleRow {
            icon: "bedtime"
            label: L10n.t("Suspender el equipo después de")
            entry: root.find("uspend")
        }

        SectionHeader {
            text: L10n.t("No interrumpir")
        }

        ToggleRow {
            icon: "coffee"
            text: L10n.t("Mantener activo")
            subtext: L10n.t("El equipo no se bloquea ni se suspende por inactividad mientras esté activado")
            checked: RuntimeState.inhibitIdle
            onToggled: RuntimeState.inhibitIdle = checked
        }
        ToggleRow {
            icon: "music_note"
            text: L10n.t("Esperar mientras suena algo")
            subtext: L10n.t("La música y los vídeos impiden que el equipo se suspenda")
            checked: GlobalConfig.general.idle.inhibitWhenAudio
            onToggled: GlobalConfig.general.idle.inhibitWhenAudio = checked
        }
        ToggleRow {
            visible: root.battery !== null
            icon: "battery_charging_full"
            text: L10n.t("Esperar mientras carga")
            checked: GlobalConfig.general.idle.inhibitWhenCharging
            onToggled: GlobalConfig.general.idle.inhibitWhenCharging = checked
        }
        ToggleRow {
            icon: "lock_clock"
            text: L10n.t("Bloquear antes de suspender")
            subtext: L10n.t("Pide la contraseña al volver")
            checked: GlobalConfig.general.idle.lockBeforeSleep
            onToggled: GlobalConfig.general.idle.lockBeforeSleep = checked
        }
    }

    component IdleRow: ChoiceRow {
        id: row

        property var entry: null
        readonly property int now: entry?.enabled ? entry.timeout : 0

        visible: entry !== null
        options: [...new Set([...root.times.slice(0, -1), ...(now > 0 ? [now] : [])])].sort((a, b) => a - b).concat(0).map(s => ({ text: root.label(s), value: s }))
        current: now
        onChosen: v => {
            if (v > 0)
                entry.timeout = v;
            entry.enabled = v > 0;
        }
    }
}
