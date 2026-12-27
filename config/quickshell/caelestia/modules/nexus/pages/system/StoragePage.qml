pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var disks: (data.value ?? []).filter(d => d.size > 0)
    readonly property var main: disks.find(d => d.target === "/") ?? null
    readonly property var kinds: ({
            apps: ["apps", L10n.t("Aplicaciones instaladas"), L10n.t("Paquetes de pacman y AUR"), "apps/apps.instaladas"],
            paquetes: ["package_2", L10n.t("Paquetes descargados"), L10n.t("Copias que guarda pacman para poder volver atrás"), ""],
            temporales: ["auto_delete", L10n.t("Archivos temporales"), L10n.t("Carpeta ~/.cache"), ""],
            papelera: ["delete", L10n.t("Papelera"), L10n.t("Lo que has borrado y aún se puede recuperar"), ""],
            DOWNLOAD: ["download", L10n.t("Descargas"), "", ""],
            DOCUMENTS: ["description", L10n.t("Documentos"), "", ""],
            PICTURES: ["image", L10n.t("Imágenes"), "", ""],
            VIDEOS: ["movie", L10n.t("Vídeos"), "", ""],
            MUSIC: ["music_note", L10n.t("Música"), "", ""]
        })
    readonly property var chunks: [...(space.value ?? [])].filter(p => p.size > 0).sort((a, b) => b.size - a.size)

    title: L10n.t("Almacenamiento")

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
                    text: L10n.t("Sistema (/) — %1").arg(Medidas.gib(root.main?.size ?? 0))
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
                        text: L10n.t("%1 en uso").arg(Medidas.gib(root.main?.used ?? 0))
                        color: Fluent.text2
                        font: Fluent.font(12)
                    }
                    StyledText {
                        text: L10n.t("%1 disponibles").arg(Medidas.gib(root.main?.avail ?? 0))
                        color: Fluent.text2
                        font: Fluent.font(12)
                    }
                }
            }
        }

        Card {
            visible: !space.value
            icon: "query_stats"
            label: L10n.t("En qué se va el espacio")
            subtext: space.busy ? L10n.t("Midiendo tus carpetas con la prioridad más baja; puede tardar un par de minutos…") : L10n.t("Recorre tus carpetas para medirlas. No borra nada.")

            LoadingIndicator {
                visible: space.busy
            }
            TextButton {
                visible: !space.busy
                type: TextButton.Tonal
                text: L10n.t("Analizar")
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
                    text: L10n.t("Limpiar")
                    disabled: Paquetes.running
                    onClicked: Paquetes.start("cache")
                }
                TextButton {
                    visible: part.modelData.id === "papelera"
                    type: TextButton.Tonal
                    text: L10n.t("Vaciar")
                    onClicked: empty.open = true
                }
            }
        }

        SectionHeader {
            text: L10n.t("Unidades")
        }

        Repeater {
            model: root.disks

            Expander {
                id: disk

                required property var modelData

                icon: modelData.hdd ? "hard_drive_2" : "hard_drive"
                label: modelData.target === "/" ? L10n.t("Sistema (/)") : modelData.target
                subtext: L10n.t("%1 · %2 disponibles de %3").arg(modelData.modelo || modelData.src).arg(Medidas.gib(modelData.avail)).arg(Medidas.gib(modelData.size))

                InfoRow {
                    inner: true
                    label: L10n.t("Partición")
                    value: disk.modelData.src
                }
                InfoRow {
                    inner: true
                    label: L10n.t("Sistema de archivos")
                    value: disk.modelData.fs
                }
                InfoRow {
                    inner: true
                    label: L10n.t("Tipo de unidad")
                    value: disk.modelData.hdd ? L10n.t("Disco duro (HDD)") : L10n.t("Estado sólido (SSD)")
                }
                InfoRow {
                    inner: true
                    label: L10n.t("En uso")
                    value: `${Medidas.gib(disk.modelData.used)} (${Math.round(disk.modelData.used / disk.modelData.size * 100)} %)`
                }
            }
        }
    }

    Process {
        id: trash

        command: ["gio", "trash", "--empty"]
        onExited: data.reload()
    }

    ContentDialog {
        id: empty

        title: L10n.t("¿Vaciar la papelera?")
        message: L10n.t("Se borrará para siempre todo lo que hay en la papelera. No se puede deshacer.")
        acceptLabel: L10n.t("Vaciar")
        accentCancel: true
        onAccepted: trash.running = true
    }
}
