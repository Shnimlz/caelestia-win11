pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Micrófono")

    PageColumn {
        page: root

        ToggleRow {
            icon: "mic"
            text: L10n.t("Acceso al micrófono")
            subtext: Audio.source ? L10n.t("Apagarlo silencia %1 para todas las aplicaciones").arg(Audio.source.description || Audio.source.name) : L10n.t("No hay ningún micrófono")
            disabled: !Audio.source
            checked: !!Audio.source && !Audio.sourceMuted
            onToggled: Audio.setStreamMuted(Audio.source, !checked)
        }

        SectionHeader {
            text: L10n.t("Lo están usando ahora")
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
                subtext: L10n.t("Escuchando")
            }
        }

        Card {
            visible: users.count === 0
            icon: "check_circle"
            label: L10n.t("Ninguna aplicación está usando el micrófono")
        }
    }
}
