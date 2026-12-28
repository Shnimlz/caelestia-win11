pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property string query
    property string sort: "name"
    readonly property var info: data.value ?? ({})
    readonly property var apps: {
        const q = query.toLowerCase();
        const list = [...DesktopEntries.applications.values].filter(a => !a.noDisplay && a.name.toLowerCase().includes(q));
        const size = a => info[a.id]?.size ?? -1;
        const date = a => info[a.id]?.fecha ?? 0;
        return list.sort((a, b) => sort === "size" ? size(b) - size(a) : sort === "date" ? date(b) - date(a) : a.name.localeCompare(b.name));
    }

    title: L10n.t("Aplicaciones instaladas")

    Datos {
        id: data

        cmd: "apps"
    }

    Connections {
        function onEnded(kind: string, ok: bool): void {
            if (ok)
                data.reload();
        }

        target: Paquetes
    }

    PageColumn {
        page: root

        TransactionCard {
            kinds: ["quitar"]
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            spacing: 12

            SearchBar {
                Layout.preferredWidth: 300
                placeholderText: L10n.t("Buscar aplicaciones")
                onTextChanged: root.query = text
            }
            Item {
                Layout.fillWidth: true
            }
            StyledText {
                text: L10n.t("%1 aplicaciones").arg(root.apps.length)
                color: Fluent.text2
            }
            Sorter {}
        }

        // Solo se crean las filas a la vista: suele haber cientos
        ListView {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: count * 72
            interactive: false
            spacing: 4
            model: ScriptModel {
                values: root.apps
            }
            // La lista entera mide lo que su contenido; lo que recicla es lo que queda fuera de la página
            displayMarginBeginning: 0
            cacheBuffer: 0
            height: count * 72

            delegate: Loader {
                id: slot

                required property DesktopEntry modelData
                required property int index
                readonly property real seenFrom: root.flickable.contentY - list.mapToItem(root.flickable.contentItem, 0, 0).y
                readonly property bool near: y + 68 > seenFrom - 300 && y < seenFrom + root.flickable.height + 300

                width: list.width
                height: 68
                active: near
                sourceComponent: AppRow {
                    app: slot.modelData
                }
            }
        }
    }

    component Sorter: ChoiceBox {
        options: [{ text: L10n.t("Nombre (A a Z)"), value: "name" }, { text: L10n.t("Tamaño (de grande a pequeño)"), value: "size" }, { text: L10n.t("Fecha de instalación"), value: "date" }]
        current: root.sort
        onChosen: v => root.sort = v
    }

    component AppRow: Card {
        id: row

        required property DesktopEntry app
        readonly property var pkg: root.info[app?.id] ?? null

        implicitHeight: 68
        image: Quickshell.iconPath(app?.icon ?? "", "application-x-executable")
        label: app?.name ?? ""
        labelLines: 1
        subtext: pkg ? `${pkg.pkg} · ${pkg.version ?? ""}${pkg.fecha ? ` · ${Medidas.date(pkg.fecha * 1000)}` : ""}` : L10n.t("Instalada fuera de pacman")
        clickable: true
        onClicked: {
            root.nState.selectedApp = app;
            root.nState.openSubPage("apps.info");
        }

        StyledText {
            text: row.pkg?.size ? Medidas.bytes(row.pkg.size) : ""
            color: Fluent.text2
        }
        TextButton {
            visible: !!row.pkg
            type: TextButton.Tonal
            disabled: Paquetes.running
            text: Paquetes.running && Paquetes.kind === "quitar" && Paquetes.targets.includes(row.pkg?.pkg) ? L10n.t("Quitando…") : L10n.t("Desinstalar")
            onClicked: {
                ask.check(row.app, row.pkg.pkg);
            }
        }
    }

    ContentDialog {
        id: ask

        property var app
        property string pkg
        property var preview: null
        readonly property var others: (preview?.lista ?? []).map(p => p.name).filter(n => n !== pkg)
        readonly property real freed: (preview?.lista ?? []).reduce((a, p) => a + p.size, 0)

        function check(app: var, pkg: string): void {
            ask.app = app;
            ask.pkg = pkg;
            preview = null;
            open = true;
            lookup.command = [Paquetes.script, "previa", pkg];
            lookup.running = true;
        }

        title: preview?.error ? L10n.t("No se puede desinstalar %1").arg(app?.name ?? "") : L10n.t("¿Desinstalar %1?").arg(app?.name ?? "")
        message: preview === null ? L10n.t("Mirando qué más se quitaría…") : preview.error ? L10n.t("Otros programas lo necesitan:\n\n%1").arg(preview.error.split("\n").slice(1, 6).join("\n") || preview.error) : L10n.t("Se liberarán %1. %2 Tus archivos y ajustes en tu carpeta personal se conservan.").arg(Medidas.bytes(freed)).arg(others.length === 0 ? L10n.t("Solo se quita «%1».").arg(pkg) : L10n.t("Con «%1» se van %2: %3%4.").arg(pkg).arg(others.length === 1 ? L10n.t("una dependencia que ya no usaría nadie") : L10n.t("%1 dependencias que ya no usaría nadie").arg(others.length)).arg(others.slice(0, 12).join(", ")).arg(others.length > 12 ? "…" : ""))
        acceptLabel: L10n.t("Desinstalar")
        acceptAllowed: preview !== null && !preview.error && !Paquetes.running
        accentCancel: true
        onAccepted: Paquetes.start("quitar", [pkg])

        // Antes de preguntar se mira qué más se iría, sin tocar nada
        Process {
            id: lookup

            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        ask.preview = JSON.parse(text);
                    } catch (e) {
                        ask.preview = { error: L10n.t("No se pudo consultar a pacman"), lista: [] };
                    }
                }
            }
        }
    }
}
