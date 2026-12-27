pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import qs.components.containers
import qs.components.filedialog
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent
import qs.modules.taskmgr

// «Ejecutar» (Win+R), abajo a la izquierda como siempre. Con `task`, es «Crear una tarea nueva» del
// Administrador de tareas, con la casilla de administrador.
Singleton {
    id: root

    property bool open
    property bool task
    property string error // lo que no se encontró
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]

    function show(asTask: bool): void {
        task = asTask;
        error = "";
        open = true;
    }

    function toggle(): void {
        if (open)
            open = false;
        else
            show(false);
    }

    Connections {
        function onLaunched(): void {
            root.open = false;
        }

        function onFailed(text: string): void {
            root.error = text;
        }

        target: RunCommands
    }

    LazyLoader {
        active: root.open

        StyledWindow {
            id: win

            property real left: 12
            property real bottom: 60

            screen: root.screen
            name: "win11-run"
            anchors.left: true
            anchors.bottom: true
            margins.left: left - 40
            margins.bottom: bottom - 40
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            implicitWidth: box.width + 80
            implicitHeight: box.height + 80 + 230 // sitio para la lista, que se abre hacia arriba
            mask: Region {
                item: box

                Region {
                    x: field.listShown ? box.x + list.x : 0
                    y: field.listShown ? box.y + list.y : 0
                    width: field.listShown ? list.width : 0
                    height: field.listShown ? list.height : 0
                }
            }

            Component.onCompleted: {
                input.text = RunCommands.history[0] ?? "";
                input.selectAll();
                input.forceActiveFocus();
            }

            RectangularShadow {
                anchors.fill: box
                radius: 8
                blur: 36
                offset.y: 10
                color: Qt.rgba(0, 0, 0, 0.45)
            }

            Rectangle {
                id: box

                x: 40
                y: parent.height - 40 - height
                width: 424
                height: root.error ? errorView.implicitHeight : view.implicitHeight
                radius: 8
                color: Fluent.solid
                border.width: 1
                border.color: Fluent.light ? Qt.rgba(0, 0, 0, 0.2) : Qt.rgba(1, 1, 1, 0.14)

                // Subir un poco al aparecer, como las ventanas de Windows
                transform: Translate {
                    id: rise

                    y: 14
                    Component.onCompleted: y = 0

                    Behavior on y {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // --- Ventana normal
                Column {
                    id: view

                    width: parent.width
                    visible: !root.error

                    Title {
                        text: root.task ? L10n.t("Crear una tarea nueva") : L10n.t("Ejecutar")
                        onClosed: root.open = false
                    }

                    Item {
                        width: parent.width
                        height: 60

                        RunIcon {
                            x: 16
                            y: 10
                        }

                        StyledText {
                            x: 66
                            y: 8
                            width: parent.width - x - 16
                            text: L10n.t("Escribe el nombre del programa, carpeta, documento o recurso de Internet que quieres abrir con Linux.")
                            font: Fluent.font(12)
                            wrapMode: Text.WordWrap
                        }
                    }

                    Item {
                        id: field

                        property bool listShown
                        property var matches: []

                        width: parent.width
                        height: 44

                        StyledText {
                            x: 16
                            anchors.verticalCenter: input.verticalCenter
                            text: L10n.t("Abrir:")
                            font: Fluent.font(12)
                        }

                        TextFieldBase {
                            id: input

                            x: 66
                            y: 4
                            width: parent.width - x - 16
                            rightPadding: 32
                            font: Fluent.font(13)
                            onTextEdited: {
                                list.current = -1;
                                complete.exec([RunCommands.script, "rutas", text]);
                            }

                            Keys.onPressed: event => {
                                event.accepted = true;
                                switch (event.key) {
                                case Qt.Key_Return:
                                case Qt.Key_Enter:
                                    if (list.current >= 0 && field.listShown)
                                        input.text = field.matches[list.current];
                                    field.listShown = false;
                                    root.submit(input.text, (root.task && admin.checked) || (event.modifiers & Qt.ControlModifier && event.modifiers & Qt.ShiftModifier));
                                    return;
                                case Qt.Key_Escape:
                                    if (field.listShown)
                                        field.listShown = false;
                                    else
                                        root.open = false;
                                    return;
                                case Qt.Key_Down:
                                case Qt.Key_Up:
                                    if (!field.listShown) {
                                        field.showHistory();
                                        return;
                                    }
                                    list.current = (list.current + (event.key === Qt.Key_Down ? 1 : -1) + field.matches.length) % field.matches.length;
                                    input.text = field.matches[list.current];
                                    return;
                                case Qt.Key_Tab:
                                    if (field.listShown && field.matches.length) {
                                        input.text = field.matches[Math.max(0, list.current)];
                                        complete.exec([RunCommands.script, "rutas", input.text]);
                                        return;
                                    }
                                }
                                event.accepted = false;
                            }

                            MouseArea {
                                anchors.right: parent.right
                                width: 30
                                height: parent.height
                                cursorShape: Qt.ArrowCursor
                                onClicked: field.listShown ? field.listShown = false : field.showHistory()

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    text: "keyboard_arrow_down"
                                    size: 15
                                    color: Fluent.text2
                                }
                            }
                        }

                        function showHistory(): void {
                            matches = RunCommands.history.slice(0, 8);
                            list.current = -1;
                            listShown = matches.length > 0;
                            input.forceActiveFocus();
                        }

                        Process {
                            id: complete

                            workingDirectory: RunCommands.home
                            stdout: StdioCollector {
                                onStreamFinished: {
                                    const q = input.text.toLowerCase();
                                    const old = RunCommands.history.filter(h => h.toLowerCase().startsWith(q));
                                    const found = text.split("\n").filter(l => l);
                                    field.matches = q ? [...new Set([...old, ...found])].filter(m => m.toLowerCase() !== q).slice(0, 8) : [];
                                    field.listShown = field.matches.length > 0 && input.activeFocus;
                                }
                            }
                        }
                    }

                    Casilla {
                        id: admin

                        x: 66
                        width: parent.width - 82
                        visible: root.task
                        text: L10n.t("Crear esta tarea con privilegios de administrador.")
                        onToggled: checked = !checked
                    }

                    Item {
                        width: 1
                        height: 12
                    }

                    Footer {
                        Button {
                            text: L10n.t("Aceptar")
                            type: ButtonBase.Filled
                            disabled: !input.text.trim()
                            onClicked: root.submit(input.text, root.task && admin.checked)
                        }
                        Button {
                            text: L10n.t("Cancelar")
                            onClicked: root.open = false
                        }
                        Button {
                            text: L10n.t("E&xaminar…").replace("&", "")
                            onClicked: browse.open()
                        }
                    }
                }

                // --- «No se encuentra…»
                Column {
                    id: errorView

                    width: parent.width
                    visible: !!root.error

                    Title {
                        text: root.error
                        onClosed: root.back(input)
                    }

                    Item {
                        width: parent.width
                        height: Math.max(56, errorText.implicitHeight + 24)

                        Rectangle {
                            x: 18
                            y: 8
                            width: 32
                            height: 32
                            radius: 16
                            color: "#d13438"

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: "close"
                                size: 20
                                weight: Font.Medium
                                color: "#ffffff"
                            }
                        }

                        StyledText {
                            id: errorText

                            x: 66
                            y: 8
                            width: parent.width - x - 16
                            text: L10n.t("Linux no encuentra «%1». Asegúrate de que el nombre esté escrito correctamente e inténtalo de nuevo.").arg(root.error)
                            font: Fluent.font(12)
                            wrapMode: Text.Wrap
                        }
                    }

                    Footer {
                        Button {
                            id: okBtn

                            text: L10n.t("Aceptar")
                            type: ButtonBase.Filled
                            focus: true
                            onClicked: root.back(input)
                        }
                    }

                    Item {
                        id: errorKeys

                        focus: !!root.error
                        onFocusChanged: {
                            if (focus)
                                forceActiveFocus();
                        }
                        Keys.onPressed: event => {
                            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Escape, Qt.Key_Space].includes(event.key))
                                root.back(input);
                        }
                    }
                }

                // --- Lista del cuadro, encima de todo
                Rectangle {
                    id: list

                    property int current: -1

                    x: input.x
                    y: field.y + input.y - height - 4
                    width: input.width
                    height: field.matches.length * 28 + 8
                    visible: field.listShown
                    radius: 6
                    color: Fluent.flyout
                    border.width: 1
                    border.color: Fluent.flyoutStroke

                    Column {
                        x: 4
                        y: 4
                        width: parent.width - 8

                        Repeater {
                            model: field.matches

                            Rectangle {
                                id: option

                                required property string modelData
                                required property int index

                                width: parent.width
                                height: 28
                                radius: 4
                                color: optionMouse.containsMouse || list.current === index ? Fluent.hover : "transparent"

                                StyledText {
                                    x: 8
                                    width: parent.width - 16
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: option.modelData
                                    font: Fluent.font(13)
                                    elide: Text.ElideMiddle
                                }

                                MouseArea {
                                    id: optionMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        input.text = option.modelData;
                                        field.listShown = false;
                                        input.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                }
            }

            FileDialog {
                id: browse

                title: L10n.t("Examinar")
                onAccepted: path => {
                    input.text = path.includes(" ") ? `"${path}"` : path;
                    input.forceActiveFocus();
                }
            }

            component Title: Item {
                id: titleRow

                property string text

                signal closed

                width: box.width
                height: 40

                MouseArea {
                    property point from

                    anchors.fill: parent
                    onPressed: event => from = Qt.point(event.x, event.y)
                    onPositionChanged: event => {
                        win.left = Math.max(0, Math.min(root.screen.width - box.width, win.left + event.x - from.x));
                        win.bottom = Math.max(0, Math.min(root.screen.height - box.height, win.bottom - event.y + from.y));
                    }
                }

                RunIcon {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    size: 16
                }

                StyledText {
                    x: 40
                    width: parent.width - 96
                    anchors.verticalCenter: parent.verticalCenter
                    text: titleRow.text
                    font: Fluent.font(12)
                    elide: Text.ElideRight
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 1
                    y: 1
                    width: 46
                    height: 31
                    topRightRadius: 7
                    color: closeMouse.containsMouse ? closeMouse.pressed ? "#c84031" : "#c42b1c" : "transparent"

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "close"
                        size: 15
                        color: closeMouse.containsMouse ? "#ffffff" : Fluent.text
                    }
                    MouseArea {
                        id: closeMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: titleRow.closed()
                    }
                }
            }

            component Footer: Rectangle {
                default property alias buttons: row.data

                x: 1
                width: box.width - 2
                height: 64
                bottomLeftRadius: 7
                bottomRightRadius: 7
                color: Fluent.mica

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Fluent.divider
                }

                Row {
                    id: row

                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                }
            }

            component Button: TextButton {
                type: ButtonBase.Tonal
                minWidth: 104
                font: Fluent.font(13)
            }
        }
    }

    function submit(text: string, admin: bool): void {
        RunCommands.run(text, admin);
    }

    function back(input: Item): void {
        error = "";
        Qt.callLater(() => {
            input.selectAll();
            input.forceActiveFocus();
        });
    }
}
