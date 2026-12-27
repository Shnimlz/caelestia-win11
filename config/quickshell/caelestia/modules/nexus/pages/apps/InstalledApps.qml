pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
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

    title: "Aplicaciones instaladas"

    Datos {
        id: data

        cmd: "apps"
    }

    PageColumn {
        page: root

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            spacing: 12

            SearchBar {
                Layout.preferredWidth: 300
                placeholderText: "Buscar aplicaciones"
                onTextChanged: root.query = text
            }
            Item {
                Layout.fillWidth: true
            }
            StyledText {
                text: `${root.apps.length} aplicaciones`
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
        options: [{ text: "Nombre (A a Z)", value: "name" }, { text: "Tamaño (de grande a pequeño)", value: "size" }, { text: "Fecha de instalación", value: "date" }]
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
        subtext: pkg ? `${pkg.pkg} · ${pkg.version ?? ""}${pkg.fecha ? ` · ${Medidas.date(pkg.fecha * 1000)}` : ""}` : "Instalada fuera de pacman"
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
            text: "Desinstalar"
            onClicked: {
                ask.app = row.app;
                ask.pkg = row.pkg.pkg;
                ask.open = true;
            }
        }
    }

    ContentDialog {
        id: ask

        property var app
        property string pkg

        title: `¿Desinstalar ${app?.name ?? ""}?`
        message: `Se quitará el paquete «${pkg}» y las dependencias que solo use él. La terminal te enseñará la lista y pedirá tu confirmación antes de tocar nada.`
        acceptLabel: "Desinstalar"
        accentCancel: true
        onAccepted: Terminal.run(`sudo pacman -Rns '${pkg}'`, `Desinstalar ${app.name}`)
    }
}
