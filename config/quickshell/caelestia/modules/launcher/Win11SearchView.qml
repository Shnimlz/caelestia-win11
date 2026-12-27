pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import qs.services
import qs.components
import qs.modules.bar.components
import qs.modules.nexus
import qs.modules.launcher.services
import qs.utils
import "items"

// Búsqueda de Windows 11: mejor coincidencia y grupos a la izquierda, ficha del resultado a la derecha
Item {
    id: root

    required property ScreenState screenState
    required property string query
    property int filter: 0
    property int current: 0

    readonly property var apps: query && filter < 2 ? Apps.search(query).filter(a => a && !a.noDisplay).slice(0, 8) : []
    readonly property var files: {
        const q = query.trim().toLowerCase();
        return q && (filter === 0 || filter === 2) ? Win11Recent.files.filter(f => f.name.toLowerCase().includes(q)).slice(0, 6) : [];
    }

    // Los mismos resultados que el buscador de Configuración
    readonly property var settings: query.trim() && (filter === 0 || filter === 3) ? PageRegistry.search(query).slice(0, filter === 3 ? 12 : 4).map(h => ({ page: h.route, name: h.title, path: h.path, icon: h.icon })) : []

    readonly property var results: [...apps.map(a => ({ app: a })), ...settings.map(s => ({ setting: s })), ...files.map(f => ({ file: f }))]
    readonly property var chosen: results[Math.min(current, results.length - 1)] ?? null

    // Filas de la columna izquierda: títulos de grupo y resultados con su posición
    readonly property var rows: {
        const out = [];
        root.results.forEach((r, i) => {
            const kind = root.kindOf(r);
            if (i === 0)
                out.push({ title: L10n.t("Mejor coincidencia") });
            else if (i === 1 || kind !== root.kindOf(root.results[i - 1]))
                out.push({ title: ({ app: L10n.t("Aplicaciones"), setting: L10n.t("Configuración"), file: L10n.t("Documentos") })[kind] });
            out.push({ result: r, at: i, best: i === 0 });
        });
        return out;
    }

    function kindOf(result: var): string {
        return result?.file ? "file" : result?.setting ? "setting" : "app";
    }

    function step(delta: int): void {
        current = Math.max(0, Math.min(results.length - 1, current + delta));
    }

    function open(result: var): void {
        if (!result)
            return;
        if (result.file)
            Win11Recent.open(result.file);
        else if (result.setting)
            WindowFactory.create(null, {}, result.setting.page);
        else
            Apps.launch(result.app);
        root.screenState.launcher = false;
    }

    function iconOf(result: var): string {
        if (result?.setting)
            return Qt.resolvedUrl(`../nexus/icons/${result.setting.icon}.svg`);
        return result?.file ? result.file.icon : Quickshell.iconPath(result?.app?.icon, "application-x-executable");
    }

    function nameOf(result: var): string {
        return result?.file?.name ?? result?.setting?.name ?? result?.app?.name ?? "";
    }

    onQueryChanged: current = 0
    onFilterChanged: current = 0

    Row {
        id: tabs

        x: 32
        y: 4
        height: 40
        spacing: 4

        Repeater {
            model: [L10n.t("Todo"), L10n.t("Aplicaciones"), L10n.t("Documentos"), L10n.t("Configuración")]

            Win11Surface {
                id: tab

                required property string modelData
                required property int index

                width: label.implicitWidth + 24
                height: 36
                onClicked: root.filter = index

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: tab.modelData
                    color: root.filter === tab.index ? Win11.text : Win11.text2
                    font: Win11.font(13, root.filter === tab.index ? Font.DemiBold : Font.Normal)
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: root.filter === tab.index ? 16 : 0
                    height: 3
                    radius: 1.5
                    color: Win11.accent

                    Behavior on width {
                        NumberAnimation {
                            duration: 167
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.results.length === 0
        text: L10n.t("No hay resultados para «%1»").arg(root.query)
        color: Win11.text2
        font: Win11.font(14)
    }

    Column {
        x: 32
        y: 52
        width: 330

        Repeater {
            model: root.rows

            Loader {
                id: row

                required property var modelData

                width: parent?.width ?? 0
                height: modelData.title ? 34 : modelData.best ? 64 : 36
                sourceComponent: modelData.title ? groupTitle : hit

                Component {
                    id: groupTitle

                    Text {
                        leftPadding: 4
                        verticalAlignment: Text.AlignVCenter
                        text: row.modelData.title
                        color: Win11.text
                        font: Win11.font(12, Font.DemiBold)
                    }
                }

                Component {
                    id: hit

                    Win11Surface {
                        id: entry

                        readonly property bool marked: row.modelData.at === root.current

                        selected: marked
                        onClicked: root.open(row.modelData.result)
                        onHoveredChanged: {
                            if (hovered)
                                root.current = row.modelData.at;
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: entry.marked ? 16 : 0
                            radius: 1.5
                            color: Win11.accent

                            Behavior on height {
                                NumberAnimation {
                                    duration: 120
                                }
                            }
                        }

                        IconImage {
                            id: hitIcon

                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: row.modelData.best ? 32 : 16
                            source: root.iconOf(row.modelData.result)
                        }

                        Column {
                            anchors.left: hitIcon.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: root.nameOf(row.modelData.result)
                                color: Win11.text
                                font: Win11.font(row.modelData.best ? 14 : 12, row.modelData.best ? Font.DemiBold : Font.Normal)
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: row.modelData.best
                                text: ({ app: L10n.t("Aplicación"), setting: L10n.t("Configuración del sistema"), file: L10n.t("Documento") })[root.kindOf(row.modelData.result)]
                                color: Win11.text2
                                font: Win11.font(12)
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.top: parent.top
        anchors.topMargin: 56
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: parent.width - 32 * 2 - 330 - 16
        visible: root.chosen !== null
        radius: 8
        color: Win11.card
        border.width: 1
        border.color: Win11.divider

        Column {
            anchors.fill: parent
            anchors.margins: 16

            Item {
                width: 1
                height: 16
            }

            IconImage {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitSize: 64
                source: root.iconOf(root.chosen)
            }

            Item {
                width: 1
                height: 14
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.nameOf(root.chosen)
                color: Win11.text
                font: Win11.font(20, Font.DemiBold)
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                topPadding: 4
                horizontalAlignment: Text.AlignHCenter
                text: root.chosen?.file ? L10n.t("Documento · %1").arg(Win11.ago(root.chosen.file.date)) : root.chosen?.setting ? L10n.t("Configuración del sistema") : L10n.t("Aplicación")
                color: Win11.text2
                font: Win11.font(12)
            }

            Item {
                width: 1
                height: 20
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Win11.divider
            }

            Item {
                width: 1
                height: 10
            }

            Repeater {
                model: {
                    const r = root.chosen;
                    if (!r)
                        return [];
                    const list = [{ icon: "open_in_new", text: L10n.t("Abrir"), run: () => root.open(r) }];
                    if (r.setting)
                        return list;
                    if (r.file) {
                        list.push({ icon: "folder_open", text: L10n.t("Abrir ubicación de archivos"), run: () => {
                                Win11Recent.openFolder(r.file);
                                root.screenState.launcher = false;
                            } });
                        return list;
                    }
                    const favs = [...(GlobalConfig.launcher.favouriteApps ?? [])];
                    const pinned = favs.findIndex(f => f === r.app.id || Strings.testRegexList([f], r.app.id));
                    list.push({ icon: pinned >= 0 ? "keep_off" : "keep", text: pinned >= 0 ? L10n.t("Desanclar de Inicio") : L10n.t("Anclar a Inicio"), run: () => {
                            GlobalConfig.launcher.favouriteApps = pinned >= 0 ? favs.filter((_, i) => i !== pinned) : [...favs, r.app.id];
                        } });
                    void TaskbarPins.apps;
                    list.push({ icon: "bottom_panel_open", text: TaskbarPins.isPinned(r.app.id) ? L10n.t("Desanclar de la barra de tareas") : L10n.t("Anclar a la barra de tareas"), run: () => TaskbarPins.toggle(r.app.id) });
                    for (const action of [...(r.app.actions ?? [])].slice(0, 4))
                        list.push({ icon: "arrow_outward", text: action.name, run: () => {
                                action.execute();
                                root.screenState.launcher = false;
                            } });
                    return list;
                }

                Win11Surface {
                    id: act

                    required property var modelData

                    width: parent?.width ?? 0
                    height: 36
                    onClicked: modelData.run()

                    Win11Icon {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: act.modelData.icon
                        size: 18
                    }

                    Text {
                        x: 42
                        width: parent.width - 50
                        anchors.verticalCenter: parent.verticalCenter
                        text: act.modelData.text
                        color: Win11.text
                        font: Win11.font(13)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
