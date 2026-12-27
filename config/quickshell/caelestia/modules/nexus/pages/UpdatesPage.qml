pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var repo: Updates.ready.filter(u => !u.aur)
    readonly property var aur: Updates.ready.filter(u => u.aur)

    readonly property bool busy: Paquetes.running
    readonly property var kinds: ["repos", "aur", "todo"]

    title: "Linux Update"
    Component.onCompleted: {
        if (!Paquetes.running)
            Updates.refreshIfStale();
    }

    // Del AUR se compila código que no ha revisado nadie más: se avisa una vez y con nombres
    function install(kind: string): void {
        if (kind !== "repos" && aur.length > 0) {
            ask.kind = kind;
            ask.open = true;
        } else {
            Paquetes.start("repos");
        }
    }

    Connections {
        function onEnded(kind: string, ok: bool): void {
            if (root.kinds.includes(kind))
                Updates.check();
        }

        target: Paquetes
    }

    ContentDialog {
        id: ask

        property string kind

        title: root.aur.length === 1 ? "¿Instalar 1 paquete del AUR?" : `¿Instalar ${root.aur.length} paquetes del AUR?`
        message: `${root.aur.map(u => u.name).join(", ")}.\n\nLos publica la comunidad y se compilan en tu equipo con tu usuario, sin que nadie los revise antes. Puede tardar varios minutos.`
        acceptLabel: kind === "todo" ? "Instalar todas" : "Instalar"
        onAccepted: Paquetes.start(kind)
    }

    PageColumn {
        page: root

        Item {
            Layout.fillWidth: true
            Layout.bottomMargin: 20
            implicitHeight: 84

            Image {
                id: badge

                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 68
                height: 68
                sourceSize: Qt.size(136, 136)
                source: Qt.resolvedUrl("../icons/updates.svg")

                RotationAnimator on rotation {
                    running: Updates.checking || (root.busy && root.kinds.includes(Paquetes.kind))
                    from: 0
                    to: 360
                    duration: 1600
                    loops: Animation.Infinite
                    onStopped: badge.rotation = 0
                }
            }

            Column {
                x: 92
                width: parent.width - x - go.width - 16
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: root.busy && root.kinds.includes(Paquetes.kind) ? "Instalando actualizaciones" : Updates.checking ? "Buscando actualizaciones…" : !Updates.checked ? "Todavía no se ha comprobado" : Updates.count > 0 ? "Hay actualizaciones disponibles" : "Está todo actualizado"
                    font: Fluent.font(20, Font.DemiBold)
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    text: Updates.checked ? `Última comprobación: ${Medidas.dateTime(Updates.checkedAt)}` : "Consulta los repositorios de pacman y el AUR"
                    color: Fluent.text2
                    elide: Text.ElideRight
                }
            }

            TextButton {
                id: go

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                disabled: Updates.checking || root.busy
                text: Updates.count > 0 ? "Instalar todas" : "Buscar actualizaciones"
                onClicked: {
                    if (Updates.count > 0)
                        root.install(root.repo.length === 0 ? "aur" : root.aur.length > 0 ? "todo" : "repos");
                    else
                        Updates.check();
                }
            }
        }

        TransactionCard {}

        InfoBar {
            visible: Updates.error !== ""
            severity: "error"
            title: "No se pudo comprobar"
            message: Updates.error
        }
        InfoBar {
            visible: Updates.needsReboot
            severity: "warning"
            title: "Reinicio pendiente"
            message: "El kernel se ha actualizado y sigues usando el anterior. Hasta que reinicies, puede que no carguen algunos dispositivos nuevos."
        }

        Expander {
            visible: root.repo.length > 0
            icon: "deployed_code"
            label: root.repo.length === 1 ? "1 paquete de los repositorios" : `${root.repo.length} paquetes de los repositorios`
            subtext: "Oficiales de Arch y CachyOS"
            open: root.repo.length <= 12
            trailing: [
                TextButton {
                    visible: root.aur.length > 0
                    type: TextButton.Tonal
                    disabled: root.busy
                    text: "Instalar solo estos"
                    onClicked: root.install("repos")
                }
            ]

            Repeater {
                model: root.repo

                UpdateRow {}
            }
        }
        Expander {
            visible: root.aur.length > 0
            icon: "group_work"
            label: root.aur.length === 1 ? "1 paquete del AUR" : `${root.aur.length} paquetes del AUR`
            subtext: "Los mantiene la comunidad; revísalos antes de instalar"
            open: root.aur.length <= 12
            trailing: [
                TextButton {
                    visible: root.repo.length > 0
                    type: TextButton.Tonal
                    disabled: root.busy
                    text: "Instalar solo estos"
                    onClicked: root.install("aur")
                }
            ]

            Repeater {
                model: root.aur

                UpdateRow {}
            }
        }

        InfoBar {
            visible: Updates.waiting.length > 0
            severity: "warning"
            title: Updates.waiting.length === 1 ? "1 paquete retenido" : `${Updates.waiting.length} paquetes retenidos`
            message: `${Updates.waiting.map(u => u.name).join(", ")}. Una versión más nueva puede quitar piezas que usan tu barra y esta ventana, y no arrancarían. No los actualices tampoco desde la terminal: espera a que los dots la admitan.`
        }

        SectionHeader {
            text: "Más opciones"
        }

        Card {
            visible: Updates.count > 0
            icon: "refresh"
            label: "Volver a buscar"

            TextButton {
                type: TextButton.Tonal
                disabled: Updates.checking || root.busy
                text: "Buscar actualizaciones"
                onClicked: Updates.check()
            }
        }
        NavRow {
            icon: "history"
            text: "Historial de actualizaciones"
            subtext: "Lo que ha instalado, actualizado y quitado pacman"
            onClicked: root.nState.openSubPage("act.historial")
        }
        NavRow {
            icon: "tune"
            text: "Opciones avanzadas"
            subtext: "Servidores, paquetes huérfanos, extensiones y firmware"
            onClicked: root.nState.openSubPage("act.avanzadas")
        }
    }

    component UpdateRow: Card {
        id: row

        required property var modelData
        readonly property bool now: Paquetes.running && Paquetes.current === modelData.name
        readonly property bool done: Paquetes.active && !!Paquetes.done[modelData.name]

        inner: true
        implicitHeight: 46
        label: modelData.name

        StyledText {
            text: row.done ? "Instalado" : row.now ? "Instalando…" : `${row.modelData.old}  →  ${row.modelData.new === "latest-commit" ? "última versión" : row.modelData.new}`
            color: row.done ? Fluent.success : Fluent.text2
            font: Fluent.font(12)
        }

        MaterialIcon {
            visible: row.done
            text: "check"
            size: 16
            color: Fluent.success
        }

        LoadingIndicator {
            visible: row.now && !row.done
            implicitSize: 16
        }
    }
}
