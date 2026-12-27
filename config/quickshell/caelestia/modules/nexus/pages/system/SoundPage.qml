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

    title: "Sonido"

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: "Salida"
        }

        Expander {
            icon: "speaker"
            label: "Elige dónde reproducir el sonido"
            subtext: Audio.sink?.description || "Ningún dispositivo de salida"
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
            label: "Volumen"
            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
            muted: Audio.muted
            value: Audio.volume
            onMoved: v => Audio.setVolume(v)
            onMuteClicked: Audio.setStreamMuted(Audio.sink, !Audio.muted)
        }

        SectionHeader {
            text: "Entrada"
        }

        Expander {
            icon: "mic"
            label: "Elige un dispositivo para hablar o grabar"
            subtext: Audio.source?.description || "Ningún dispositivo de entrada"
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
            label: "Volumen de entrada"
            icon: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted)
            muted: Audio.sourceMuted
            value: Audio.sourceVolume
            onMoved: v => Audio.setSourceVolume(v)
            onMuteClicked: Audio.setStreamMuted(Audio.source, !Audio.sourceMuted)
        }

        SectionHeader {
            text: "Avanzado"
        }

        NavRow {
            icon: "instant_mix"
            text: "Mezclador de volumen"
            subtext: Audio.streams.length === 0 ? "Ninguna aplicación está reproduciendo sonido" : Audio.streams.length === 1 ? "1 aplicación reproduciendo sonido" : `${Audio.streams.length} aplicaciones reproduciendo sonido`
            onClicked: root.nState.openSubPage("sonido.apps")
        }

        StepperRow {
            icon: "volume_up"
            label: "Volumen máximo"
            subtext: "Por encima del 100 % el sonido puede distorsionar (%)"
            value: Math.round(GlobalConfig.services.maxVolume * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.services.maxVolume = v / 100
        }

        RowButton {
            visible: GlobalConfig.general.apps.audio.length > 0
            icon: "open_in_new"
            text: "Más configuraciones de sonido"
            subtext: `Abre ${GlobalConfig.general.apps.audio[0] ?? ""}`
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached([...GlobalConfig.general.apps.audio])
        }
    }

    component VolumeCard: SliderRow {
        id: card

        property bool muted

        signal muteClicked

        valueLabel: Math.round(value * 100)
        subtext: muted ? "Silenciado" : ""

        IconButton {
            parent: card.trailing
            type: IconButton.Text
            icon: card.muted ? "volume_off" : "volume_up"
            iconSize: 18
            onClicked: card.muteClicked()
        }
    }
}
