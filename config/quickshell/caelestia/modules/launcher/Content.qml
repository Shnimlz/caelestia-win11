pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services
import qs.modules.nexus
import "items"

// Menú Inicio de Windows 11. Escribir pasa a la búsqueda; con el prefijo de acciones (`>`) salen las
// órdenes de Caelestia de siempre (calculadora, esquemas, fondos…).
Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    // 0 anclados, 1 todas las aplicaciones, 2 recientes
    property int view: 0
    readonly property bool commands: search.text.startsWith(GlobalConfig.launcher.actionPrefix)
    readonly property bool searching: search.text.length > 0

    function hide(): void {
        root.screenState.launcher = false;
    }

    function session(command: var): void {
        root.hide();
        if (!SessionManager.exec(command))
            Quickshell.execDetached(command);
    }

    function closeMenus(): void {
        contextMenu.close();
        userMenu.open = powerMenu.open = false;
    }

    implicitWidth: searching ? 780 : 640
    implicitHeight: Math.min(root.maxHeight, 720)

    Behavior on implicitWidth {
        enabled: root.screenState.launcher

        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        function onLauncherChanged(): void {
            if (root.screenState.launcher) {
                search.forceActiveFocus();
                return;
            }
            search.text = "";
            root.view = 0;
            home.reset();
            root.closeMenus();
        }

        function onSessionChanged(): void {
            if (!root.screenState.session)
                search.forceActiveFocus();
        }

        target: root.screenState
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Win11.background
        border.width: 1
        border.color: Win11.outline

        // Clic en un hueco: cierra los menús abiertos, sin llegar a la capa de abajo
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.closeMenus()
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"
        x: 32
        y: 32
        width: parent.width - 64
        height: 36
        topPadding: 0
        bottomPadding: 0
        leftPadding: 42
        color: Win11.text
        font: Win11.font(14)
        placeholderText: L10n.t("Busca aplicaciones, configuración y documentos")
        placeholderTextColor: Win11.text2
        bg.color: Win11.field
        bg.radius: 18
        bg.border.width: 1
        bg.border.color: Win11.divider
        searchIcon.visible: false

        onAccepted: {
            if (root.commands) {
                const item = commandList.currentList?.currentItem;
                if (!item)
                    return;
                if (commandList.showWallpapers) {
                    if (Colours.scheme === "dynamic" && item.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.setWallpaper(item.modelData.path);
                    root.hide();
                } else if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `)) {
                    item.onClicked();
                } else {
                    item.modelData.onClicked(commandList.currentList);
                }
            } else if (root.searching) {
                results.open(results.chosen);
            } else if (root.view === 0) {
                home.launchMarked();
            }
        }

        Keys.onPressed: event => {
            const dx = event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_Left ? -1 : 0;
            const dy = event.key === Qt.Key_Down ? 1 : event.key === Qt.Key_Up ? -1 : 0;
            if (event.key === Qt.Key_Escape) {
                if (contextMenu.isOpen || userMenu.open || powerMenu.open)
                    root.closeMenus();
                else if (root.searching)
                    search.text = "";
                else if (root.view !== 0)
                    root.view = 0;
                else
                    root.hide();
            } else if (root.searching && dy) {
                if (!root.commands)
                    results.step(dy);
                else if (dy > 0)
                    commandList.currentList?.incrementCurrentIndex();
                else
                    commandList.currentList?.decrementCurrentIndex();
            } else if (!root.searching && root.view === 0 && (dx || dy)) {
                home.move(dx, dy);
            } else {
                return;
            }
            event.accepted = true;
        }

        Component.onCompleted: forceActiveFocus()

        Win11Icon {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "search"
            size: 18
            color: Win11.text2
        }

        // Subrayado de acento al escribir, recortado a la forma de píldora
        ClippingRectangle {
            anchors.fill: parent
            radius: 18
            color: "transparent"
            opacity: root.searching ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 2
                color: Win11.accent
            }
        }
    }

    Item {
        id: body

        anchors.top: search.bottom
        anchors.topMargin: 12
        anchors.bottom: root.searching ? parent.bottom : footer.top
        anchors.left: parent.left
        anchors.right: parent.right
        clip: true

        Item {
            id: pages

            // 0 en los anclados, 1 en las listas
            property real slide: root.view === 0 ? 0 : 1

            anchors.fill: parent
            opacity: root.searching ? 0 : 1
            visible: opacity > 0

            Behavior on slide {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutExpo
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }

            Win11HomeView {
                id: home

                x: -pages.slide * 160 + (parent.width - width) / 2
                width: 640
                height: parent.height
                opacity: 1 - pages.slide
                visible: opacity > 0
                enabled: root.view === 0 && !root.searching
                screenState: root.screenState
                onOpenAllApps: {
                    all.recent = false;
                    all.reset();
                    root.view = 1;
                }
                onOpenRecent: {
                    all.recent = true;
                    all.reset();
                    root.view = 2;
                }
                onContextMenuRequested: (app, src, x, y) => contextMenu.openFor(app, src, x, y)
            }

            Win11AllAppsView {
                id: all

                x: (1 - pages.slide) * 160 + (parent.width - width) / 2
                width: 640
                height: parent.height
                opacity: pages.slide
                visible: opacity > 0
                enabled: root.view !== 0 && !root.searching
                screenState: root.screenState
                onGoBack: root.view = 0
                onContextMenuRequested: (app, src, x, y) => contextMenu.openFor(app, src, x, y)
            }
        }

        Win11SearchView {
            id: results

            anchors.fill: parent
            query: root.commands ? "" : search.text
            screenState: root.screenState
            opacity: root.searching && !root.commands ? 1 : 0
            visible: opacity > 0
            enabled: root.searching && !root.commands

            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        Item {
            id: commandBox

            anchors.fill: parent
            anchors.leftMargin: 32
            anchors.rightMargin: 32
            anchors.bottomMargin: 24
            visible: root.commands

            ContentList {
                id: commandList

                anchors.fill: parent
                content: root
                screenState: root.screenState
                panels: root.panels
                maxHeight: commandBox.height
                search: search
                padding: Tokens.padding.large
                rounding: 8
            }
        }
    }

    Rectangle {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 1
        height: 63
        bottomLeftRadius: 7
        bottomRightRadius: 7
        color: Win11.footer
        opacity: root.searching ? 0 : 1
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        MouseArea {
            anchors.fill: parent
            onPressed: root.closeMenus()
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Win11.divider
        }

        Win11Surface {
            x: 51
            anchors.verticalCenter: parent.verticalCenter
            width: user.implicitWidth + 24
            height: 40
            selected: userMenu.open
            onClicked: {
                const show = !userMenu.open;
                root.closeMenus();
                userMenu.open = show;
            }

            Row {
                id: user

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                ClippingRectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 16
                    color: Win11.control

                    Win11Icon {
                        anchors.centerIn: parent
                        visible: face.status !== Image.Ready
                        text: "person"
                        size: 20
                    }

                    Image {
                        id: face

                        anchors.fill: parent
                        source: `file://${Quickshell.env("HOME")}/.face`
                        sourceSize: Qt.size(64, 64)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Quickshell.env("USER") || L10n.t("Usuario")
                    color: Win11.text
                    font: Win11.font(12)
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 51
            anchors.verticalCenter: parent.verticalCenter

            Win11Surface {
                width: 40
                height: 40
                onClicked: {
                    WindowFactory.create();
                    root.hide();
                }

                Win11Icon {
                    anchors.centerIn: parent
                    text: "settings"
                    size: 19
                }
            }

            Win11Surface {
                width: 40
                height: 40
                selected: powerMenu.open
                onClicked: {
                    const show = !powerMenu.open;
                    root.closeMenus();
                    powerMenu.open = show;
                }

                Win11Icon {
                    anchors.centerIn: parent
                    text: "power_settings_new"
                    size: 19
                }
            }
        }
    }

    Win11Menu {
        id: userMenu

        x: 52
        y: parent.height - 64 - height + 4
        upwards: true
        menuWidth: 308
        entries: [
            { icon: "manage_accounts", text: L10n.t("Cambiar la configuración de la cuenta"), run: () => {
                    WindowFactory.create(null, {}, "accounts");
                    root.hide();
                } },
            { icon: "lock", text: L10n.t("Bloquear"), run: () => root.session(["loginctl", "lock-session"]) },
            { icon: "logout", text: L10n.t("Cerrar sesión"), run: () => root.session(Config.session.commands.logout) }
        ]
    }

    Win11Menu {
        id: powerMenu

        x: parent.width - 52 - width
        y: parent.height - 64 - height + 4
        upwards: true
        menuWidth: 168
        entries: [
            { icon: "lock", text: L10n.t("Bloquear"), run: () => root.session(["loginctl", "lock-session"]) },
            { icon: "bedtime", text: L10n.t("Suspender"), run: () => root.session(["systemctl", "suspend"]) },
            { icon: "power_settings_new", text: L10n.t("Apagar"), run: () => root.session(Config.session.commands.shutdown) },
            { icon: "restart_alt", text: L10n.t("Reiniciar"), run: () => root.session(Config.session.commands.reboot) }
        ]
    }

    Win11ContextMenu {
        id: contextMenu

        screenState: root.screenState
    }
}
