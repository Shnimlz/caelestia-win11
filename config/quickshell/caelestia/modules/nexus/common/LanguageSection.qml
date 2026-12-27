pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Idioma para mostrar y paquetes de idioma, como en Windows
ColumnLayout {
    id: root

    readonly property var all: data.value ?? []
    readonly property var installed: all.filter(l => l.instalado)
    readonly property var others: all.filter(l => !l.instalado)

    function pretty(code: string): string {
        const n = Qt.locale(code).nativeLanguageName;
        return n ? n[0].toUpperCase() + n.slice(1) : code;
    }

    spacing: 4

    Datos {
        id: data

        script: "modules/nexus/idiomas.sh"
        cmd: "lista"
    }

    Process {
        id: act

        function go(...args): void {
            exec([Quickshell.shellPath("modules/nexus/idiomas.sh"), ...args]);
        }

        onExited: data.reload()
    }

    Connections {
        function onEnded(): void {
            data.reload();
        }

        target: Paquetes
    }

    SectionHeader {
        first: true
        text: L10n.t("Idioma")
    }

    ChoiceRow {
        icon: "translate"
        label: L10n.t("Idioma para mostrar")
        subtext: L10n.t("La barra, el menú Inicio, Configuración y el resto del shell aparecerán en este idioma")
        options: [{ text: L10n.t("El del sistema (%1)").arg(root.pretty(L10n.system)), value: "" }, ...root.installed.map(l => ({ text: l.nombre, value: l.codigo }))]
        current: L10n.chosen ? L10n.language : ""
        onChosen: v => L10n.set(v)
    }

    Card {
        icon: "language"
        label: L10n.t("Idiomas instalados")
        subtext: L10n.t("Los paquetes de idioma se descargan del repositorio de los dots")

        LoadingIndicator {
            visible: data.busy || act.running
            implicitSize: 18
        }
        TextButton {
            text: L10n.t("Agregar un idioma")
            disabled: act.running
            onClicked: add.open = true
        }
    }

    TransactionCard {
        kinds: ["instalar"]
    }

    Repeater {
        model: ScriptModel {
            objectProp: "codigo"
            values: root.installed
        }

        Expander {
            id: lang

            required property var modelData
            readonly property bool active: L10n.language === modelData.codigo
            readonly property var missing: modelData.paquetes.filter(p => !p.puesto).map(p => p.name)

            icon: "translate"
            label: modelData.nombre
            subtext: [L10n.t("Paquete de idioma"), active ? L10n.t("idioma para mostrar") : "", modelData.nueva > modelData.version ? L10n.t("hay una versión nueva") : ""].filter(x => x).join(", ")
            trailing: [
                TextButton {
                    visible: lang.modelData.nueva > lang.modelData.version
                    type: TextButton.Tonal
                    disabled: act.running
                    text: L10n.t("Actualizar")
                    onClicked: act.go("instalar", lang.modelData.codigo)
                }
            ]

            InfoRow {
                inner: true
                label: L10n.t("Textos traducidos")
                value: String(lang.modelData.dots + lang.modelData.shell)
            }
            InfoRow {
                inner: true
                label: L10n.t("Versión")
                value: lang.modelData.version
            }
            Card {
                inner: true
                visible: lang.modelData.paquetes.length > 0
                label: L10n.t("Características opcionales")
                subtext: lang.missing.length ? L10n.t("Corrector ortográfico y manuales: %1").arg(lang.missing.join(", ")) : L10n.t("Corrector ortográfico y manuales instalados")

                TextButton {
                    visible: lang.missing.length > 0
                    type: TextButton.Tonal
                    disabled: Paquetes.running
                    text: L10n.t("Instalar")
                    onClicked: Paquetes.start("instalar", lang.missing)
                }
            }
            Card {
                inner: true
                label: L10n.t("Quitar este idioma")
                subtext: lang.active ? L10n.t("Elige antes otro idioma para mostrar") : ""

                TextButton {
                    type: TextButton.Tonal
                    disabled: lang.active || act.running
                    text: L10n.t("Quitar")
                    onClicked: act.go("quitar", lang.modelData.codigo)
                }
            }
        }
    }

    ContentDialog {
        id: add

        property string query
        property string chosen

        title: L10n.t("Elegir un idioma para instalar")
        message: root.others.length ? "" : L10n.t("Ya tienes todos los que hay publicados. Para añadir otro, traduce idiomas/en.json en el repositorio.")
        acceptLabel: root.others.length ? L10n.t("Instalar") : ""
        cancelLabel: root.others.length ? L10n.t("Cancelar") : L10n.t("Cerrar")
        acceptAllowed: chosen !== ""
        onAccepted: act.go("instalar", chosen)
        content: ColumnLayout {
            visible: root.others.length > 0
            spacing: 2

            SearchBar {
                Layout.fillWidth: true
                Layout.bottomMargin: 6
                placeholderText: L10n.t("Escribe el nombre de un idioma…")
                onTextChanged: add.query = text.toLowerCase()
            }
            Repeater {
                model: root.others.filter(l => `${l.nombre} ${l.codigo}`.toLowerCase().includes(add.query))

                RadioRow {
                    required property var modelData

                    text: modelData.nombre
                    checked: add.chosen === modelData.codigo
                    onClicked: add.chosen = modelData.codigo
                }
            }
        }
    }
}
