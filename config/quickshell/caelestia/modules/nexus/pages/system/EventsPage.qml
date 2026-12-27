pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Visor de eventos: el registro de systemd desde que se encendió el equipo
PageBase {
    id: root

    property string query
    property string unit: WindowFactory.eventUnit
    property string level: unit ? "6" : "4"
    property int limit: 40
    readonly property var shown: {
        const q = query.toLowerCase();
        return (data.value ?? []).filter(e => !q || `${e.o} ${e.u} ${e.m}`.toLowerCase().includes(q));
    }

    function face(p: int): var {
        if (p <= 2)
            return { name: L10n.t("Crítico"), icon: "dangerous", ink: Fluent.critical };
        if (p === 3)
            return { name: L10n.t("Error"), icon: "error", ink: Fluent.critical };
        if (p === 4)
            return { name: L10n.t("Advertencia"), icon: "warning", ink: Fluent.caution };
        return { name: L10n.t("Información"), icon: "info", ink: Fluent.accent };
    }

    title: L10n.t("Visor de eventos")
    Component.onDestruction: WindowFactory.eventUnit = ""

    Datos {
        id: data

        script: "modules/nexus/equipo.py"
        cmd: "eventos"
        args: [root.level, root.unit]
        onArgsChanged: {
            if (value !== null)
                reload();
        }
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Lo que el sistema y los programas anotaron desde que encendiste el equipo. Es normal que haya advertencias aunque todo funcione.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.unit !== ""
            title: L10n.t("Solo se muestra %1").arg(root.unit)
            action: L10n.t("Ver todo")
            onClicked: root.unit = ""
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            SearchBar {
                Layout.preferredWidth: 300
                placeholderText: L10n.t("Buscar en el registro")
                onTextChanged: {
                    root.query = text;
                    root.limit = 40;
                }
            }
            Item {
                Layout.fillWidth: true
            }
            ChoiceBox {
                options: [{ text: L10n.t("Críticos"), value: "2" }, { text: L10n.t("Errores"), value: "3" }, { text: L10n.t("Advertencias y errores"), value: "4" }, { text: L10n.t("Todo"), value: "6" }]
                current: root.level
                onChosen: v => {
                    root.limit = 40;
                    root.level = v;
                }
            }
            TextButton {
                Layout.leftMargin: 8
                type: TextButton.Tonal
                text: L10n.t("Actualizar")
                disabled: data.busy
                onClicked: data.reload()
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "k"
                values: root.shown.slice(0, root.limit)
            }

            Expander {
                id: entry

                required property var modelData
                readonly property var kind: root.face(modelData.p)

                icon: kind.icon
                label: modelData.m.split("\n")[0]
                subtext: [kind.name, modelData.o, new Date(modelData.t).toLocaleString(L10n.locale, "d MMM, HH:mm:ss"), modelData.v > 1 ? L10n.t("%1 veces seguidas").arg(modelData.v) : ""].filter(x => x).join("  •  ")

                Item {
                    Layout.fillWidth: true
                    implicitHeight: full.implicitHeight + 28

                    TextEdit {
                        id: full

                        x: 58
                        y: 14
                        width: parent.width - 76
                        text: entry.modelData.m
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.Wrap
                        color: Fluent.text
                        selectionColor: Fluent.accent
                        selectedTextColor: Fluent.onAccent
                        font.family: "monospace"
                        font.pixelSize: 12
                    }
                }
                InfoRow {
                    inner: true
                    visible: value !== ""
                    label: L10n.t("Servicio")
                    value: entry.modelData.u
                }
                Card {
                    inner: true
                    label: entry.modelData.pid ? L10n.t("Id. de proceso %1").arg(entry.modelData.pid) : L10n.t("Acciones")

                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Copiar")
                        onClicked: Quickshell.execDetached(["wl-copy", "--", `${new Date(entry.modelData.t).toISOString()} ${entry.modelData.o}: ${entry.modelData.m}`])
                    }
                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Buscar en línea")
                        onClicked: Quickshell.execDetached(["xdg-open", `https://www.google.com/search?q=${encodeURIComponent(`${entry.modelData.o} ${entry.modelData.m.slice(0, 160)}`)}`])
                    }
                }
            }
        }

        TextButton {
            Layout.topMargin: 8
            visible: root.shown.length > root.limit
            type: TextButton.Tonal
            text: L10n.t("Mostrar más (%1)").arg(root.shown.length - root.limit)
            onClicked: root.limit += 40
        }
        StyledText {
            visible: data.value !== null && root.shown.length === 0
            text: L10n.t("No hay eventos de este tipo")
            color: Fluent.text2
        }
    }
}
