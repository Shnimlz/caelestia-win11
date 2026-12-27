pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Administrador de dispositivos: el hardware agrupado como en Windows
PageBase {
    id: root

    property string query
    readonly property var kinds: [
        { id: "pantalla", name: L10n.t("Adaptadores de pantalla"), icon: "developer_board" },
        { id: "red", name: L10n.t("Adaptadores de red"), icon: "lan" },
        { id: "bateria", name: L10n.t("Baterías"), icon: "battery_full" },
        { id: "bluetooth", name: "Bluetooth", icon: "bluetooth" },
        { id: "camara", name: L10n.t("Cámaras"), icon: "photo_camera" },
        { id: "almacenamiento", name: L10n.t("Controladoras de almacenamiento"), icon: "storage" },
        { id: "usb", name: L10n.t("Controladoras de bus serie universal"), icon: "usb" },
        { id: "sonido", name: L10n.t("Controladoras de sonido"), icon: "volume_up" },
        { id: "hid", name: L10n.t("Dispositivos de interfaz de usuario (HID)"), icon: "settings_input_component" },
        { id: "seguridad", name: L10n.t("Dispositivos de seguridad"), icon: "security" },
        { id: "sistema", name: L10n.t("Dispositivos del sistema"), icon: "memory_alt" },
        { id: "multimedia", name: L10n.t("Dispositivos multimedia"), icon: "movie" },
        { id: "usbd", name: L10n.t("Dispositivos USB"), icon: "usb" },
        { id: "equipo", name: L10n.t("Equipo"), icon: "computer" },
        { id: "mandos", name: L10n.t("Mandos de juego"), icon: "sports_esports" },
        { id: "monitor", name: L10n.t("Monitores"), icon: "monitor" },
        { id: "mouse", name: L10n.t("Mouse y otros dispositivos señaladores"), icon: "mouse" },
        { id: "procesador", name: L10n.t("Procesadores"), icon: "memory" },
        { id: "teclado", name: L10n.t("Teclados"), icon: "keyboard" },
        { id: "disco", name: L10n.t("Unidades de disco"), icon: "hard_drive" },
        { id: "optico", name: L10n.t("Unidades de CD-ROM"), icon: "album" }
    ]
    readonly property var groups: {
        const q = query.toLowerCase();
        return kinds.map(k => Object.assign({ list: (data.value?.[k.id] ?? []).filter(d => !q || `${d.n} ${d.driver} ${k.name}`.toLowerCase().includes(q)) }, k)).filter(k => k.list.length);
    }
    readonly property int broken: groups.reduce((a, g) => a + g.list.filter(d => d.falla).length, 0)

    title: L10n.t("Administrador de dispositivos")

    Datos {
        id: data

        script: "modules/nexus/equipo.py"
        cmd: "dispositivos"
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.broken > 0
            severity: "warning"
            title: L10n.n(root.broken, "%1 dispositivo no tiene controlador", "%1 dispositivos no tienen controlador")
            message: L10n.t("Está marcado con un aviso. Suele bastar con actualizar el kernel o instalar el firmware.")
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            StyledText {
                Layout.fillWidth: true
                text: Quickshell.env("HOSTNAME") || (data.value?.equipo?.[0]?.n ?? "")
                font: Fluent.font(14, Font.DemiBold)
            }
            SearchBar {
                Layout.preferredWidth: 260
                placeholderText: L10n.t("Buscar dispositivos")
                onTextChanged: root.query = text
            }
            TextButton {
                Layout.leftMargin: 8
                type: TextButton.Tonal
                text: L10n.t("Buscar cambios")
                disabled: data.busy
                onClicked: data.reload()
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: root.groups
            }

            Expander {
                id: group

                required property var modelData

                icon: modelData.icon
                label: modelData.name
                subtext: modelData.list.length > 1 ? String(modelData.list.length) : modelData.list[0].n
                open: modelData.list.some(d => d.falla)

                Repeater {
                    model: group.modelData.list

                    InfoRow {
                        required property var modelData

                        inner: true
                        label: modelData.n
                        subtext: [modelData.tipo, modelData.driver ? L10n.t("controlador %1").arg(modelData.driver) : modelData.falla ? L10n.t("sin controlador") : ""].filter(x => x).join("  •  ")
                        value: modelData.falla ? "⚠" : modelData.id.startsWith("/devices") ? "" : modelData.id
                    }
                }
            }
        }
    }
}
