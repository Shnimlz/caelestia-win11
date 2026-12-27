pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Caelestia.Config
import Caelestia.State
import qs.services
import qs.utils
import qs.modules.launcher.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Inicio")

    PageColumn {
        id: column

        page: root
        spacing: 0

        DeviceHeader {
            nState: root.nState
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.cappedWidth > 760 ? 2 : 1
            columnSpacing: 12
            rowSpacing: 12
            uniformCellWidths: true

            // --- Recomendada
            Tile {
                title: L10n.t("Configuración recomendada")
                text: L10n.t("Ajustes recientes y de uso habitual")

                TileRow {
                    icon: "volume_up"
                    label: L10n.t("Sonido")
                    onClicked: root.nState.open("system/sonido")
                }
                TileRow {
                    icon: "sports_esports"
                    label: L10n.t("Modo de juego")
                    toggle: true
                    checked: RuntimeState.gameMode
                    onClicked: RuntimeState.gameMode = !RuntimeState.gameMode
                }
                TileRow {
                    icon: "do_not_disturb_on"
                    label: L10n.t("No molestar")
                    toggle: true
                    checked: PersistentState.doNotDisturb
                    onClicked: PersistentState.doNotDisturb = !PersistentState.doNotDisturb
                }
                TileRow {
                    icon: "bottom_panel_open"
                    label: L10n.t("Barra de tareas")
                    onClicked: root.nState.open("wallpaper/panel.barra")
                }
            }

            // --- Personalización
            Tile {
                title: L10n.t("Personaliza tu dispositivo")
                text: L10n.t("Elige un tema")

                // Posiciones calculadas a mano: un Grid que reparte su propio ancho entre los hijos y a la vez lo
                // toma de ellos deja a Qt recolocando sin fin (bloqueaba el shell al abrir la ventana)
                Item {
                    id: themes

                    readonly property real cell: Math.floor((width - 16) / 3)
                    readonly property real cellHeight: Math.round(cell * 0.6)

                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    implicitHeight: cellHeight * 2 + 8

                    Repeater {
                        model: ThemePicks.list

                        ThemeTile {
                            required property int index

                            x: (index % 3) * (themes.cell + 8)
                            y: Math.floor(index / 3) * (themes.cellHeight + 8)
                            width: themes.cell
                            height: themes.cellHeight
                        }
                    }
                }

                ChoiceRow {
                    inner: true
                    Layout.leftMargin: -58
                    Layout.rightMargin: -46
                    label: L10n.t("Modo de color")
                    icon: ""
                    options: [{ text: L10n.t("Oscuro"), value: "dark" }, { text: L10n.t("Claro"), value: "light" }]
                    current: Fluent.light ? "light" : "dark"
                    onChosen: v => Fluent.setMode(v)
                }

                LinkText {
                    text: L10n.t("Explorar más fondos, colores y temas")
                    onClicked: root.nState.open("wallpaper")
                }
            }

            // --- Bluetooth
            Tile {
                readonly property var devices: Bluetooth.devices.values.filter(d => d.paired).sort((a, b) => b.connected - a.connected).slice(0, 3)

                title: L10n.t("Dispositivos Bluetooth")
                text: L10n.t("Administra, agrega y quita dispositivos")

                TileRow {
                    image: "devices"
                    label: L10n.t("Bluetooth")
                    line: Bluetooth.defaultAdapter?.enabled ? L10n.t("Visible como «%1»").arg(SysInfo.hostname) : ""
                    toggle: true
                    disabled: !Bluetooth.defaultAdapter
                    checked: Bluetooth.defaultAdapter?.enabled ?? false
                    onClicked: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                }

                Repeater {
                    model: ScriptModel {
                        values: Bluetooth.defaultAdapter?.enabled ? [...Bluetooth.devices.values].filter(d => d.paired).sort((a, b) => b.connected - a.connected).slice(0, 2) : []
                    }

                    TileRow {
                        required property BluetoothDevice modelData

                        icon: Icons.getBluetoothIcon(modelData?.icon ?? "")
                        label: modelData?.name ?? ""
                        line: modelData?.connected ? modelData.batteryAvailable ? L10n.t("Conectado, batería %1 %").arg(Math.round(modelData.battery * 100)) : L10n.t("Conectado") : L10n.t("Emparejado")
                        onClicked: {
                            root.nState.selectedBtDevice = modelData;
                            root.nState.open("devices/bt.info");
                        }
                    }
                }

                LinkText {
                    text: L10n.t("Ver todos los dispositivos")
                    onClicked: root.nState.open("devices")
                }
            }

            // --- Almacenamiento
            Tile {
                title: L10n.t("Almacenamiento")
                text: L10n.t("Tus discos de un vistazo")

                Repeater {
                    model: (disks.value ?? []).filter(d => d.target !== "/boot" && !d.target.startsWith("/boot/")).slice(0, 3)

                    ColumnLayout {
                        id: disk

                        required property var modelData

                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true

                            StyledText {
                                Layout.fillWidth: true
                                text: disk.modelData.target === "/" ? L10n.t("Sistema (/)") : disk.modelData.target.split("/").pop()
                                elide: Text.ElideRight
                            }
                            StyledText {
                                text: L10n.t("%1 disponibles de %2").arg(Medidas.gib(disk.modelData.avail)).arg(Medidas.gib(disk.modelData.size))
                                color: Fluent.text2
                                font: Fluent.font(12)
                            }
                        }

                        StyledProgressBar {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            value: disk.modelData.used / disk.modelData.size
                            fgColour: value > 0.9 ? Fluent.critical : Fluent.accent
                        }
                    }
                }

                LinkText {
                    Layout.topMargin: 8
                    text: L10n.t("Ver el detalle del almacenamiento")
                    onClicked: root.nState.open("system/almacenamiento")
                }
            }
        }
    }

    Datos {
        id: disks

        cmd: "discos"
    }

    component Tile: ConnectedRect {
        id: tile

        property string title
        property string text
        default property alias rows: body.data

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.alignment: Qt.AlignTop
        implicitHeight: body.implicitHeight + 32
        radius: 8

        ColumnLayout {
            id: body

            x: 16
            y: 16
            width: parent.width - 32
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: tile.title
                font: Fluent.font(14, Font.DemiBold)
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                Layout.bottomMargin: 6
                text: tile.text
                color: Fluent.text2
                font: Fluent.font(12)
                elide: Text.ElideRight
            }
        }
    }

    component TileRow: Item {
        id: row

        property string icon
        property string image
        property string label
        property string line
        property bool toggle
        property bool checked
        property bool disabled

        signal clicked

        Layout.fillWidth: true
        Layout.leftMargin: -8
        Layout.rightMargin: -8
        implicitHeight: 44

        StateLayer {
            disabled: row.disabled
            onClicked: row.clicked()
        }

        MaterialIcon {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: row.icon
            text: row.icon
            size: 20
        }

        Image {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: row.image
            width: 20
            height: 20
            sourceSize: Qt.size(40, 40)
            source: row.image ? Qt.resolvedUrl(`../icons/${row.image}.svg`) : ""
        }

        Column {
            x: 44
            width: parent.width - x - 70
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                width: parent.width
                text: row.label
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                visible: text
                text: row.line
                color: Fluent.text2
                font: Fluent.font(12)
                elide: Text.ElideRight
            }
        }

        MaterialIcon {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.toggle
            text: "chevron_right"
            size: 18
            color: Fluent.text2
        }

        StyledSwitch {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: row.toggle
            enabled: false
            disabled: row.disabled
            checked: row.checked
        }
    }
}
