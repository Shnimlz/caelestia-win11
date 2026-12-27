pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.containers
import qs.services
import qs.utils
import qs.modules.nexus.controls
import qs.modules.nexus.common
import qs.modules.nexus.fluent
import qs.modules.taskmgr

// Lo que sale al hacer clic en un .exe: quién dice ser el programa y si se ejecuta. Como SmartScreen, avisa
// de lo descargado de Internet; no comprueba la firma, y así lo dice.
Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("modules/nexus/exe.py")
    property bool open
    property string file
    property var info: null
    property var state: null
    property string running // programa que se está abriendo
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]

    function show(path: string): void {
        file = path;
        info = null;
        open = true;
        look.exec([script, "info", path]);
        check.exec([script, "estado"]);
    }

    function run(apart: bool): void {
        open = false;
        Quickshell.execDetached([script, "ejecutar", file, ...(apart ? [file.split("/").pop().replace(/\.[^.]+$/, "")] : [])]);
    }

    function waiting(name: string): void {
        running = name;
        const first = state && !state.runtime;
        notify(L10n.t("Abriendo %1").arg(name), first ? L10n.t("La primera vez se prepara el entorno y se descargan unos 700 MB. Puede tardar varios minutos.") : L10n.t("Puede tardar unos segundos en aparecer."), "wine");
    }

    function ended(name: string, code: string, added: string): void {
        running = "";
        if (added)
            notify(L10n.t("Añadido al menú Inicio"), added, "wine");
        else if (code)
            notify(L10n.t("%1 se cerró con un error").arg(name), L10n.t("Código %1. Los detalles están en Configuración > Aplicaciones > Programas de Windows.").arg(code), "dialog-error");
    }

    function notify(title: string, body: string, icon: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Windows", "-i", icon, title, body]);
    }

    Process {
        id: look

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (e) {
                    root.open = false;
                    root.notify(L10n.t("No se pudo abrir"), root.file, "dialog-error");
                }
            }
        }
    }
    Process {
        id: check

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.state = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    LazyLoader {
        active: root.open && root.info !== null

        StyledWindow {
            id: win

            screen: root.screen
            name: "win11-exe"
            anchors.left: true
            anchors.right: true
            anchors.top: true
            anchors.bottom: true
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.4)
                opacity: 0
                Component.onCompleted: opacity = 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: Fluent.slow
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
            }

            RectangularShadow {
                anchors.fill: card
                radius: 8
                blur: 48
                offset.y: 16
                color: Qt.rgba(0, 0, 0, 0.5)
            }

            Rectangle {
                id: card

                property bool more

                anchors.centerIn: parent
                width: 460
                height: column.implicitHeight
                radius: 8
                color: Fluent.solid
                border.width: 1
                border.color: Fluent.light ? Qt.rgba(0, 0, 0, 0.2) : Qt.rgba(1, 1, 1, 0.14)
                focus: true
                // Intro no ejecuta: un programa desconocido no se abre por ir deprisa
                Keys.onEscapePressed: root.open = false

                ColumnLayout {
                    id: column

                    width: parent.width
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.margins: 1
                        implicitHeight: head.implicitHeight + 28
                        topLeftRadius: 7
                        topRightRadius: 7
                        color: root.info?.internet ? Fluent.cautionBack : Fluent.card

                        StyledText {
                            id: head

                            x: 24
                            width: parent.width - 48
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.info?.internet ? L10n.t("Este programa viene de Internet. ¿Quieres ejecutarlo?") : L10n.t("¿Quieres ejecutar este programa de Windows?")
                            font: Fluent.font(16, Font.DemiBold)
                            wrapMode: Text.WordWrap
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 24
                        Layout.bottomMargin: 12
                        spacing: 16

                        Image {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 48
                            sourceSize: Qt.size(96, 96)
                            source: root.info?.icono ? `file://${root.info.icono}` : Quickshell.iconPath("application-x-executable")
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            StyledText {
                                Layout.fillWidth: true
                                text: root.info?.nombre ?? ""
                                font: Fluent.font(16, Font.DemiBold)
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: L10n.t("Editor: %1").arg(root.info?.editor ? root.info.firmado ? L10n.t("%1 (sin comprobar)").arg(root.info.editor) : L10n.t("%1 (sin firma)").arg(root.info.editor) : L10n.t("desconocido"))
                                color: Fluent.text2
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: L10n.t("Archivo: %1").arg(Paths.shortenHome(root.file))
                                color: Fluent.text2
                                wrapMode: Text.WrapAnywhere
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: card.more
                                text: [root.info?.version ? L10n.t("Versión %1").arg(root.info.version) : "", root.info?.bits ? L10n.t("%1 bits").arg(root.info.bits) : "", Medidas.bytes(root.info?.size ?? 0)].filter(x => x).join("  •  ")
                                color: Fluent.text2
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        Layout.leftMargin: 24
                        Layout.rightMargin: 24
                        text: L10n.t("Se abre con Proton y con tu usuario, así que puede leer y cambiar tus archivos. Ejecútalo solo si te fías de su origen.")
                        color: Fluent.text2
                        font: Fluent.font(12)
                        wrapMode: Text.WordWrap
                    }

                    Casilla {
                        id: apart

                        Layout.leftMargin: 24
                        Layout.topMargin: 8
                        visible: card.more
                        text: L10n.t("Usar un entorno propio, aparte de los demás programas")
                        onToggled: checked = !checked
                    }

                    LinkText {
                        Layout.leftMargin: 24
                        Layout.topMargin: 8
                        text: card.more ? L10n.t("Menos información") : L10n.t("Más información")
                        onClicked: card.more = !card.more
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 24
                        Layout.topMargin: 14
                        spacing: 8
                        uniformCellSizes: true

                        TextButton {
                            Layout.fillWidth: true
                            type: root.info?.internet ? TextButton.Tonal : TextButton.Filled
                            disabled: root.state !== null && !root.state.motor
                            text: L10n.t("Ejecutar")
                            onClicked: root.run(apart.checked)
                        }
                        TextButton {
                            Layout.fillWidth: true
                            type: root.info?.internet ? TextButton.Filled : TextButton.Tonal
                            text: L10n.t("No ejecutar")
                            onClicked: root.open = false
                        }
                    }
                }
            }
        }
    }
}
