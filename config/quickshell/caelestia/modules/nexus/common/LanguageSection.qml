pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Idioma para mostrar, y los que se pueden descargar de la última publicación
ColumnLayout {
    id: root

    readonly property var installed: ["en", ...(data.value?.instalados ?? [])]
    readonly property var others: (data.value?.publicados ?? []).filter(c => !installed.includes(c))
    property string failed

    function pretty(code: string): string {
        // A secas, Qt añade el país: «Español de España», «American English»
        const n = { es: "Español", en: "English", pt: "Português (Brasil)", fr: "Français" }[code] ?? (Qt.locale(code).nativeLanguageName || code);
        return n[0].toUpperCase() + n.slice(1);
    }

    spacing: 4

    Datos {
        id: data

        script: "modules/nexus/idiomas.sh"
        cmd: "lista"
    }

    Process {
        id: get

        property string code

        command: [Quickshell.shellPath("modules/nexus/idiomas.sh"), "instalar", code]
        onExited: status => {
            root.failed = status === 0 ? "" : code;
            if (status === 0)
                L10n.set(code);
            data.reload();
        }
    }

    SectionHeader {
        first: true
        text: L10n.t("Idioma")
    }

    ChoiceRow {
        icon: "translate"
        label: L10n.t("Idioma para mostrar")
        subtext: L10n.t("La barra, el menú Inicio, Configuración y el resto del shell aparecerán en este idioma")
        options: root.installed.map(c => ({ text: root.pretty(c), value: c }))
        current: L10n.language
        onChosen: v => L10n.set(v)
    }

    Card {
        icon: "language"
        label: L10n.t("Agregar más idiomas")
        subtext: get.running ? L10n.t("Descargando %1…").arg(root.pretty(get.code)) : root.failed ? L10n.t("No se pudo descargar. Revisa tu conexión.") : L10n.t("Se descargan de la última versión publicada y se comprueban antes de instalarse")
        subtextColor: root.failed && !get.running ? Fluent.critical : Fluent.text2

        LoadingIndicator {
            visible: data.busy || get.running
            implicitSize: 18
        }
        TextButton {
            text: L10n.t("Agregar")
            disabled: get.running || data.busy
            onClicked: add.open = true
        }
    }

    ContentDialog {
        id: add

        property string chosen

        title: L10n.t("Elegir un idioma para instalar")
        message: root.others.length ? "" : L10n.t("Ya tienes todos los idiomas publicados.")
        acceptLabel: root.others.length ? L10n.t("Instalar") : ""
        cancelLabel: root.others.length ? L10n.t("Cancelar") : L10n.t("Cerrar")
        acceptAllowed: chosen !== ""
        onOpenChanged: chosen = ""
        onAccepted: {
            get.code = chosen;
            get.running = true;
        }
        content: ColumnLayout {
            visible: root.others.length > 0
            spacing: 2

            Repeater {
                model: root.others

                RadioRow {
                    required property string modelData

                    text: root.pretty(modelData)
                    checked: add.chosen === modelData
                    onClicked: add.chosen = modelData
                }
            }
        }
    }
}
