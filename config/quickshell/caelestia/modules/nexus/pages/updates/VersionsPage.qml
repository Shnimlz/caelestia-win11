pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Volver un paquete a otra versión que siga guardada en la caché, como «Desinstalar actualizaciones»
PageBase {
    id: root

    property string query
    property int limit: 30
    readonly property var shown: (data.value ?? []).filter(p => p.name.toLowerCase().includes(query.toLowerCase()))

    title: L10n.t("Revertir una actualización")

    Datos {
        id: data

        script: "modules/nexus/mantenimiento.py"
        cmd: "versiones"
    }

    Connections {
        function onEnded(kind: string): void {
            if (kind === "version")
                data.reload();
        }

        target: Paquetes
    }

    ContentDialog {
        id: ask

        property string name
        property var target: ({})

        title: L10n.t("¿Volver %1 a la versión %2?").arg(name).arg(target.version ?? "")
        message: L10n.t("Solo cambia este paquete. Si otros programas esperan la versión nueva, puede que fallen, y la próxima actualización lo volverá a subir.")
        acceptLabel: L10n.t("Volver a esa versión")
        onAccepted: Paquetes.start("version", [target.archivo])
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Reinstala una versión que ya descargaste. Para deshacer una actualización entera, usa un punto de restauración.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }
        TransactionCard {
            kinds: ["version"]
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            SearchBar {
                Layout.preferredWidth: 300
                placeholderText: L10n.t("Buscar un paquete")
                onTextChanged: {
                    root.query = text;
                    root.limit = 30;
                }
            }
            Item {
                Layout.fillWidth: true
            }
            LoadingIndicator {
                visible: data.busy
                implicitSize: 20
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "name"
                values: root.shown.slice(0, root.limit)
            }

            Expander {
                id: pack

                required property var modelData

                icon: "deployed_code"
                label: modelData.name
                subtext: L10n.t("Versión instalada: %1").arg(modelData.instalada)

                Repeater {
                    model: pack.modelData.otras

                    Card {
                        id: old

                        required property var modelData

                        inner: true
                        label: modelData.version
                        subtext: [modelData.anterior ? L10n.t("anterior") : L10n.t("más nueva"), Medidas.bytes(modelData.size), Medidas.date(modelData.fecha * 1000)].join("  •  ")

                        TextButton {
                            type: TextButton.Tonal
                            disabled: Paquetes.running
                            text: L10n.t("Usar esta")
                            onClicked: {
                                ask.name = pack.modelData.name;
                                ask.target = old.modelData;
                                ask.open = true;
                            }
                        }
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
            text: root.query ? L10n.t("Sin resultados para «%1»").arg(root.query) : L10n.t("No hay otras versiones guardadas")
            color: Fluent.text2
        }
    }
}
