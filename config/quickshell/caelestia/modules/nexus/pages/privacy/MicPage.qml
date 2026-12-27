pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Micrófono"

    PageColumn {
        page: root

        ToggleRow {
            icon: "mic"
            text: "Acceso al micrófono"
            subtext: Audio.source ? `Apagarlo silencia ${Audio.source.description || Audio.source.name} para todas las aplicaciones` : "No hay ningún micrófono"
            disabled: !Audio.source
            checked: !!Audio.source && !Audio.sourceMuted
            onToggled: Audio.setStreamMuted(Audio.source, !checked)
        }

        SectionHeader {
            text: "Lo están usando ahora"
        }

        Repeater {
            id: users

            model: ScriptModel {
                values: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink && n.audio)
            }

            Card {
                required property PwNode modelData

                icon: "graphic_eq"
                label: Audio.getStreamName(modelData)
                subtext: "Escuchando"
            }
        }

        Card {
            visible: users.count === 0
            icon: "check_circle"
            label: "Ninguna aplicación está usando el micrófono"
        }
    }
}
