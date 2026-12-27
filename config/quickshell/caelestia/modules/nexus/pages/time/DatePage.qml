pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var info: data.value ?? ({})

    title: L10n.t("Fecha y hora")

    Datos {
        id: data

        cmd: "hora"
    }
    Datos {
        id: zones

        cmd: "zonas"
    }

    // timedatectl pide permiso con el cuadro de polkit
    Process {
        id: set

        property string failure

        stderr: StdioCollector {
            onStreamFinished: set.failure = text.trim()
        }
        onExited: data.reload()
    }

    function run(...args): void {
        set.failure = "";
        set.command = ["timedatectl", ...args];
        set.running = true;
    }

    PageColumn {
        page: root

        InfoBar {
            visible: set.failure !== ""
            severity: "error"
            title: L10n.t("No se pudo cambiar")
            message: set.failure
        }

        SwitchCard {
            icon: "update"
            label: L10n.t("Ajustar hora automáticamente")
            subtext: root.info.NTPSynchronized === "yes" ? L10n.t("El reloj está sincronizado con un servidor de hora") : L10n.t("Sin sincronizar")
            on: root.info.NTP === "yes"
            onFlipped: v => root.run("set-ntp", v ? "true" : "false")
        }

        Card {
            icon: "public"
            label: L10n.t("Zona horaria")
            subtext: (root.info.Timezone ?? "…").replace(/_/g, " ")
            clickable: true
            onClicked: picker.open = true
        }

        SwitchCard {
            icon: "developer_board"
            label: L10n.t("Reloj del equipo en hora local")
            subtext: L10n.t("Solo hace falta si compartes el equipo con Windows y las horas no coinciden")
            on: root.info.LocalRTC === "yes"
            onFlipped: v => root.run("set-local-rtc", v ? "1" : "0")
        }

        NavRow {
            icon: "schedule"
            text: L10n.t("Formato de hora")
            subtext: L10n.t("12 o 24 horas")
            onClicked: root.nState.open("language/hora.region")
        }
    }

    ContentDialog {
        id: picker

        property string zone

        title: L10n.t("Zona horaria")
        acceptLabel: L10n.t("Cambiar")
        acceptAllowed: zone !== ""
        contentHeight: 360
        onOpenChanged: zone = ""
        onAccepted: root.run("set-timezone", zone)
        content: ColumnLayout {
            spacing: 8

            SearchBar {
                id: find

                Layout.fillWidth: true
                placeholderText: L10n.t("Ciudad o continente")
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: (zones.value ?? []).filter(z => z.toLowerCase().replace(/_/g, " ").includes(find.text.toLowerCase()))
                delegate: Item {
                    id: zone

                    required property string modelData

                    width: ListView.view?.width ?? 0
                    height: 36

                    StateLayer {
                        anchors.margins: 1
                        manualHoverOverride: picker.zone === zone.modelData
                        onClicked: picker.zone = zone.modelData
                    }
                    StyledText {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: zone.modelData.replace(/_/g, " ")
                    }
                }
            }
        }
    }

    // Interruptor cuyo valor lo confirma el sistema, no el clic
    component SwitchCard: Card {
        id: row

        property bool on

        signal flipped(value: bool)

        StyledText {
            text: row.on ? L10n.t("Activado") : L10n.t("Desactivado")
        }
        StyledSwitch {
            checked: row.on
            onToggled: {
                row.flipped(checked);
                checked = Qt.binding(() => row.on);
            }
        }
    }
}
