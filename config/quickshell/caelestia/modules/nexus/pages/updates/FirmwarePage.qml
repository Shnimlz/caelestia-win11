pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Firmware de la placa, los discos y los periféricos, con fwupd. Sin terminal y sin enviar informes.
PageBase {
    id: root

    readonly property var devices: data.value?.dispositivos ?? []
    readonly property var ready: devices.filter(d => d.nueva)
    readonly property bool reboot: devices.some(d => d.reinicio)

    title: L10n.t("Actualizaciones de firmware")
    Component.onCompleted: data.reload()

    Datos {
        id: data

        script: "modules/nexus/mantenimiento.py"
        cmd: "firmware"
        args: ["refrescar"]
        auto: false
    }

    Connections {
        function onEnded(kind: string): void {
            if (kind === "firmware")
                data.reload();
        }

        target: Paquetes
    }

    ContentDialog {
        id: ask

        property var list: []

        title: list.length === 1 ? L10n.t("¿Actualizar el firmware de %1?").arg(list[0].nombre) : L10n.t("¿Actualizar el firmware de %1 dispositivos?").arg(list.length)
        message: L10n.t("No apagues el equipo ni desconectes el dispositivo hasta que termine. Si es la BIOS, se instala al reiniciar.") + (list.some(d => d.corriente) ? "\n\n" + L10n.t("Conecta el cargador antes de empezar.") : "")
        acceptLabel: L10n.t("Actualizar")
        onAccepted: Paquetes.start("firmware", list.map(d => d.id))
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.reboot
            severity: "warning"
            title: L10n.t("Reinicio pendiente")
            message: L10n.t("El firmware nuevo termina de instalarse al reiniciar.")
            action: L10n.t("Reiniciar ahora")
            onClicked: Quickshell.execDetached(["systemctl", "reboot"])
        }
        TransactionCard {
            kinds: ["firmware"]
        }
        InfoBar {
            Layout.bottomMargin: 12
            visible: !Paquetes.running
            severity: data.busy || data.value === null || !data.value.hay ? "info" : root.ready.length > 0 ? "warning" : "success"
            title: data.busy ? L10n.t("Buscando firmware nuevo…") : data.value && !data.value.hay ? L10n.t("Hace falta fwupd") : root.ready.length === 0 ? L10n.t("Todo el firmware está al día") : L10n.n(root.ready.length, "Hay %1 actualización de firmware", "Hay %1 actualizaciones de firmware")
            message: data.value && !data.value.hay ? L10n.t("Es el servicio que descarga el firmware de los fabricantes.") : ""
            action: data.busy ? "" : data.value && !data.value.hay ? L10n.t("Instalar") : root.ready.length > 1 ? L10n.t("Actualizar todo") : root.ready.length === 1 ? "" : L10n.t("Volver a buscar")
            onClicked: {
                if (!data.value?.hay)
                    Paquetes.start("instalar", ["fwupd"]);
                else if (root.ready.length > 1) {
                    ask.list = root.ready;
                    ask.open = true;
                } else
                    data.reload();
            }
        }

        SectionHeader {
            visible: root.devices.length > 0
            text: L10n.t("Dispositivos")
        }

        Repeater {
            model: root.devices

            Expander {
                id: dev

                required property var modelData

                icon: /dbx|key|kek|CA$/i.test(modelData.nombre) ? "encrypted" : /bios|system|uefi/i.test(modelData.nombre) ? "developer_board" : /ssd|nvme|hdd|^ST\d|^HTS|HFS/i.test(modelData.nombre) ? "hard_drive" : "memory"
                label: modelData.nombre
                subtext: modelData.nueva ? L10n.t("Versión %1 disponible").arg(modelData.nueva) : [modelData.marca, L10n.t("Versión %1").arg(modelData.version || "—")].filter(x => x).join("  •  ")
                open: modelData.nueva !== ""
                trailing: [
                    TextButton {
                        visible: dev.modelData.nueva !== ""
                        disabled: Paquetes.running || data.busy
                        text: L10n.t("Actualizar")
                        onClicked: {
                            ask.list = [dev.modelData];
                            ask.open = true;
                        }
                    }
                ]

                InfoRow {
                    inner: true
                    label: L10n.t("Versión instalada")
                    value: dev.modelData.version || "—"
                }
                InfoRow {
                    inner: true
                    visible: dev.modelData.marca !== ""
                    label: L10n.t("Fabricante")
                    value: dev.modelData.marca
                }
                InfoRow {
                    inner: true
                    label: L10n.t("Publica actualizaciones para Linux")
                    value: dev.modelData.compatible ? L10n.t("Sí") : L10n.t("No")
                }
                InfoRow {
                    inner: true
                    visible: dev.modelData.notas !== ""
                    label: L10n.t("Novedades")
                    subtext: dev.modelData.notas
                    value: ""
                }
            }
        }
    }
}
