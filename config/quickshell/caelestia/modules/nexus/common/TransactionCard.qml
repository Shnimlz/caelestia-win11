pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Progreso de una operación con paquetes: qué hace, cuánto falta y, si se pide, lo que dice pacman
ConnectedRect {
    id: root

    property var kinds: [] // solo estas operaciones; vacío: todas
    property bool showLog
    readonly property bool mild: Paquetes.denied || Paquetes.unbuilt.length > 0
    readonly property bool mine: Paquetes.active && (kinds.length === 0 || kinds.includes(Paquetes.kind))

    // Aquí dentro se pide la contraseña mientras la tarjeta esté a la vista
    readonly property bool hosting: visible && Paquetes.running

    onHostingChanged: {
        if (hosting)
            Auth.host = root;
        else if (Auth.host === root)
            Auth.host = null;
    }

    Layout.fillWidth: true
    Layout.bottomMargin: 8
    visible: mine
    implicitHeight: body.implicitHeight + 32
    radius: 8

    ColumnLayout {
        id: body

        x: 16
        y: 16
        width: parent.width - 32
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Item {
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 2
                implicitWidth: 24
                implicitHeight: 24

                LoadingIndicator {
                    anchors.centerIn: parent
                    visible: Paquetes.running
                    implicitSize: 22
                }

                Rectangle {
                    anchors.centerIn: parent
                    visible: Paquetes.finished
                    width: 20
                    height: 20
                    radius: 10
                    color: Paquetes.ok ? Fluent.success : root.mild ? Fluent.caution : Fluent.critical

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: Paquetes.ok ? "check" : root.mild ? "priority_high" : "close"
                        size: 14
                        weight: Font.Bold
                        color: Fluent.light ? "#ffffff" : "#000000"
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: Paquetes.title
                    font: Fluent.font(14, Font.DemiBold)
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text
                    text: Paquetes.detail
                    color: Fluent.text2
                    font: Fluent.font(12)
                    wrapMode: Text.WordWrap
                    maximumLineCount: 6
                    elide: Text.ElideRight
                }
            }

            StyledText {
                visible: Paquetes.running && Paquetes.progress >= 0
                text: `${Math.round(Paquetes.progress * 100)} %`
                font: Fluent.font(20, Font.DemiBold)
            }

            TextButton {
                visible: Paquetes.finished
                type: TextButton.Tonal
                text: L10n.t("Cerrar")
                onClicked: Paquetes.dismiss()
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.leftMargin: 38
            active: Auth.embedded && Auth.flow !== null && Auth.host === root
            visible: active
            sourceComponent: AuthPrompt {}
        }

        StyledProgressBar {
            Layout.fillWidth: true
            visible: Paquetes.running
            implicitHeight: 4
            indeterminate: Paquetes.progress < 0
            value: Math.max(0, Paquetes.progress)
        }

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: [Paquetes.stage === "descargar" ? Paquetes.size : "", Paquetes.speed, Paquetes.eta ? L10n.t("quedan %1").arg(Paquetes.eta) : ""].filter(t => t).join("  ·  ")
                color: Fluent.text2
                font: Fluent.font(12)
                elide: Text.ElideRight
            }

            LinkText {
                text: root.showLog ? L10n.t("Ocultar detalles") : L10n.t("Ver detalles")
                onClicked: root.showLog = !root.showLog
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.showLog
            implicitHeight: 220
            radius: Fluent.radius
            color: Fluent.light ? Qt.rgba(0, 0, 0, 0.04) : Qt.rgba(0, 0, 0, 0.3)

            Flickable {
                id: view

                anchors.fill: parent
                anchors.margins: 10
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentHeight: log.implicitHeight
                onContentHeightChanged: {
                    if (!dragging)
                        contentY = Math.max(0, contentHeight - height);
                }

                TextEdit {
                    id: log

                    width: view.width
                    text: root.showLog ? Paquetes.lines.join("\n") : ""
                    textFormat: TextEdit.PlainText
                    readOnly: true
                    selectByMouse: true
                    color: Fluent.text2
                    selectionColor: Fluent.accent
                    selectedTextColor: Fluent.onAccent
                    font.family: "monospace"
                    font.pixelSize: 12
                    wrapMode: TextEdit.WrapAnywhere
                }
            }
        }
    }
}
