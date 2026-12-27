pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Sonido")

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: L10n.t("Salida")
        }

        Expander {
            icon: "speaker"
            label: L10n.t("Elige dónde reproducir el sonido")
            subtext: Audio.sink?.description || L10n.t("Ningún dispositivo de salida")
            open: true

            Repeater {
                model: ScriptModel {
                    values: [...Audio.sinks].sort((a, b) => (a.description || a.name).localeCompare(b.description || b.name))
                }

                RadioRow {
                    required property PwNode modelData

                    text: modelData?.description || modelData?.name || ""
                    checked: modelData?.id === Audio.sink?.id
                    onClicked: Audio.setAudioSink(modelData)
                }
            }
        }

        VolumeCard {
            label: L10n.t("Volumen")
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
            muted: Audio.muted
            value: Audio.volume
            onMoved: v => Audio.setVolume(v)
            onMuteClicked: Audio.setStreamMuted(Audio.sink, !Audio.muted)
        }

        SectionHeader {
            text: L10n.t("Entrada")
        }

        Expander {
            icon: "mic"
            label: L10n.t("Elige un dispositivo para hablar o grabar")
            subtext: Audio.source?.description || L10n.t("Ningún dispositivo de entrada")
            open: Audio.sources.length > 1

            Repeater {
                model: ScriptModel {
                    values: [...Audio.sources].sort((a, b) => (a.description || a.name).localeCompare(b.description || b.name))
                }

                RadioRow {
                    required property PwNode modelData

                    text: modelData?.description || modelData?.name || ""
                    checked: modelData?.id === Audio.source?.id
                    onClicked: Audio.setAudioSource(modelData)
                }
            }
        }

        VolumeCard {
            visible: !!Audio.source
            label: L10n.t("Volumen de entrada")
            icon: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted)
            muted: Audio.sourceMuted
            value: Audio.sourceVolume
            onMoved: v => Audio.setSourceVolume(v)
            onMuteClicked: Audio.setStreamMuted(Audio.source, !Audio.sourceMuted)
        }

        SectionHeader {
            text: L10n.t("Avanzado")
        }

        NavRow {
            icon: "instant_mix"
            text: L10n.t("Mezclador de volumen")
            subtext: Audio.streams.length === 0 ? L10n.t("Ninguna aplicación está reproduciendo sonido") : Audio.streams.length === 1 ? L10n.t("1 aplicación reproduciendo sonido") : L10n.t("%1 aplicaciones reproduciendo sonido").arg(Audio.streams.length)
            onClicked: root.nState.openSubPage("sonido.apps")
        }

        StepperRow {
            icon: "volume_up"
            label: L10n.t("Volumen máximo")
            subtext: L10n.t("Por encima del 100 % el sonido puede distorsionar (%)")
            value: Math.round(GlobalConfig.services.maxVolume * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.services.maxVolume = v / 100
        }

        RowButton {
            visible: GlobalConfig.general.apps.audio.length > 0
            icon: "open_in_new"
            text: L10n.t("Más configuraciones de sonido")
            subtext: L10n.t("Abre %1").arg(GlobalConfig.general.apps.audio[0] ?? "")
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached([...GlobalConfig.general.apps.audio])
        }
    }

    component VolumeCard: SliderRow {
        id: card

        property bool muted

        signal muteClicked

        valueLabel: Math.round(value * 100)
        subtext: muted ? L10n.t("Silenciado") : ""

        IconButton {
            parent: card.trailing
            type: IconButton.Text
            icon: card.muted ? "volume_off" : "volume_up"
            iconSize: 18
            onClicked: card.muteClicked()
        }
    }
}
