pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var days: {
        const out = [];
        for (const e of data.value ?? []) {
            const day = e.fecha.slice(0, 10);
            if (out[out.length - 1]?.day !== day)
                out.push({ day, items: [] });
            out[out.length - 1].items.push(e);
        }
        return out.slice(0, 15);
    }
    readonly property var verbs: ({ upgraded: L10n.t("Actualizado"), installed: L10n.t("Instalado"), removed: L10n.t("Quitado"), downgraded: L10n.t("Versión anterior") })

    title: L10n.t("Historial de actualizaciones")

    Datos {
        id: data

        cmd: "historial"
    }

    PageColumn {
        page: root

        Repeater {
            model: root.days

            Expander {
                id: day

                required property var modelData
                required property int index

                icon: "event"
                label: Medidas.date(new Date(`${modelData.day}T12:00:00`).getTime())
                subtext: Object.entries(root.verbs).map(([k, v]) => [modelData.items.filter(i => i.tipo === k).length, v.toLowerCase()]).filter(p => p[0] > 0).map(p => `${p[0]} ${p[1]}${p[0] > 1 && !p[1].includes(" ") ? "s" : ""}`).join(", ")
                open: index === 0

                Repeater {
                    model: day.open ? day.modelData.items.slice(0, 60) : []

                    Card {
                        required property var modelData

                        inner: true
                        implicitHeight: 46
                        label: modelData.name

                        StyledText {
                            text: `${root.verbs[modelData.tipo]} · ${modelData.version.replace("->", "→")}`
                            color: Fluent.text2
                            font: Fluent.font(12)
                        }
                    }
                }
            }
        }
    }
}
