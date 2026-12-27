pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var disks: (data.value ?? []).filter(d => d.size > 0)
    readonly property var main: disks.find(d => d.target === "/") ?? null
    readonly property var kinds: ({
            apps: ["apps", "Aplicaciones instaladas", "Paquetes de pacman y AUR", "apps/apps.instaladas"],
            paquetes: ["package_2", "Paquetes descargados", "Copias que guarda pacman para poder volver atrás", ""],
            temporales: ["auto_delete", "Archivos temporales", "Carpeta ~/.cache", ""],
            papelera: ["delete", "Papelera", "Lo que has borrado y aún se puede recuperar", ""],
            DOWNLOAD: ["download", "Descargas", "", ""],
            DOCUMENTS: ["description", "Documentos", "", ""],
            PICTURES: ["image", "Imágenes", "", ""],
            VIDEOS: ["movie", "Vídeos", "", ""],
            MUSIC: ["music_note", "Música", "", ""]
        })
    readonly property var chunks: [...(space.value ?? [])].filter(p => p.size > 0).sort((a, b) => b.size - a.size)

    title: "Almacenamiento"

    Datos {
        id: data

        cmd: "discos"
    }

    Datos {
        id: space

        cmd: "espacio"
        auto: false
    }

    PageColumn {
        page: root

        TransactionCard {
            kinds: ["cache"]
        }

        ConnectedRect {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            implicitHeight: hero.implicitHeight + 40
            visible: root.main !== null

            ColumnLayout {
                id: hero

                x: 20
                y: 20
                width: parent.width - 40
                spacing: 10

                StyledText {
                    text: `Sistema (/) — ${Medidas.gib(root.main?.size ?? 0)}`
                    font: Fluent.font(14, Font.DemiBold)
                }
                StyledProgressBar {
                    Layout.fillWidth: true
                    implicitHeight: 14
                    value: root.main ? root.main.used / root.main.size : 0
                    fgColour: value > 0.9 ? Fluent.critical : Fluent.accent
                }
                RowLayout {
                    StyledText {
                        Layout.fillWidth: true
                        text: `${Medidas.gib(root.main?.used ?? 0)} en uso`
                        color: Fluent.text2
                        font: Fluent.font(12)
                    }
                    StyledText {
                        text: `${Medidas.gib(root.main?.avail ?? 0)} disponibles`
                        color: Fluent.text2
                        font: Fluent.font(12)
                    }
                }
            }
        }

        Card {
            visible: !space.value
            icon: "query_stats"
            label: "En qué se va el espacio"
            subtext: space.busy ? "Midiendo tus carpetas con la prioridad más baja; puede tardar un par de minutos…" : "Recorre tus carpetas para medirlas. No borra nada."

            LoadingIndicator {
                visible: space.busy
            }
            TextButton {
                visible: !space.busy
                type: TextButton.Tonal
                text: "Analizar"
                onClicked: space.reload()
            }
        }

        Repeater {
            model: root.chunks

            Card {
                id: part

                required property var modelData
                readonly property var kind: root.kinds[modelData.id]

                icon: kind[0]
                label: kind[1]
                subtext: `${Medidas.bytes(modelData.size)}${kind[2] ? ` · ${kind[2]}` : ""}`
                clickable: kind[3] || !["paquetes", "temporales", "papelera"].includes(modelData.id)
                onClicked: {
                    if (kind[3])
                        root.nState.open(kind[3]);
                    else
                        Quickshell.execDetached(["xdg-open", modelData.ruta]);
                }

                StyledProgressBar {
                    Layout.preferredWidth: 160
                    value: part.modelData.size / Math.max(1, root.chunks[0].size)
                }
                TextButton {
                    visible: part.modelData.id === "paquetes"
                    type: TextButton.Tonal
                    text: "Limpiar"
                    disabled: Paquetes.running
                    onClicked: Paquetes.start("cache")
                }
                TextButton {
                    visible: part.modelData.id === "papelera"
                    type: TextButton.Tonal
                    text: "Vaciar"
                    onClicked: empty.open = true
                }
            }
        }

        SectionHeader {
            text: "Unidades"
        }

        Repeater {
            model: root.disks

            Expander {
                id: disk

                required property var modelData

                icon: modelData.hdd ? "hard_drive_2" : "hard_drive"
                label: modelData.target === "/" ? "Sistema (/)" : modelData.target
                subtext: `${modelData.modelo || modelData.src} · ${Medidas.gib(modelData.avail)} disponibles de ${Medidas.gib(modelData.size)}`

                InfoRow {
                    inner: true
                    label: "Partición"
                    value: disk.modelData.src
                }
                InfoRow {
                    inner: true
                    label: "Sistema de archivos"
                    value: disk.modelData.fs
                }
                InfoRow {
                    inner: true
                    label: "Tipo de unidad"
                    value: disk.modelData.hdd ? "Disco duro (HDD)" : "Estado sólido (SSD)"
                }
                InfoRow {
                    inner: true
                    label: "En uso"
                    value: `${Medidas.gib(disk.modelData.used)} (${Math.round(disk.modelData.used / disk.modelData.size * 100)} %)`
                }
            }
        }
    }

    ContentDialog {
        id: empty

        title: "¿Vaciar la papelera?"
        message: "Se borrará para siempre todo lo que hay en la papelera. No se puede deshacer."
        acceptLabel: "Vaciar"
        accentCancel: true
        onAccepted: Terminal.run("trash-empty", "Vaciar la papelera")
    }
}
