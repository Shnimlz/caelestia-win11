pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Marco de Configuración: barra de título, panel de navegación y página
Item {
    id: root

    readonly property NexusState nState: NexusState {
        id: nState

        onClose: root.close()
    }
    property var win: null // la ventana flotante, si la hay
    readonly property bool narrow: width < 960
    property bool drawer

    signal close

    // Medidas y tipografía de Windows para todo lo que use `Tokens` aquí dentro
    // (~/.config/caelestia/monitors/Windows11/shell.json)
    Tokens.screen: "Windows11"

    implicitWidth: Math.round(Math.min(1300, (nState.screen?.width ?? 1920) * 0.68))
    implicitHeight: Math.round(Math.min(840, (nState.screen?.height ?? 1080) * 0.78))

    focus: true
    Keys.onPressed: event => {
        if ((event.key === Qt.Key_Left && event.modifiers & Qt.AltModifier) || event.key === Qt.Key_Back) {
            nState.back();
            event.accepted = true;
        } else if (event.key === Qt.Key_F && event.modifiers & Qt.ControlModifier) {
            root.drawer = true;
            navPane.focusSearch();
            event.accepted = true;
        }
    }

    Connections {
        function onNavigated(): void {
            root.drawer = false;
        }

        target: nState
    }

    Mica {
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: event => {
            root.forceActiveFocus();
            if (event.button === Qt.BackButton)
                nState.back();
        }
    }

    // --- Barra de título
    MouseArea {
        id: titleBar

        width: parent.width
        height: 48
        onPressed: root.forceActiveFocus()
        onPositionChanged: {
            if (pressed && root.win)
                root.win.startSystemMove();
        }
        onDoubleClicked: root.toggleMaximized()

        IconButton {
            id: backBtn

            x: 4
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 44
            implicitHeight: 36
            type: IconButton.Text
            icon: "arrow_back"
            iconSize: 17
            disabled: !nState.canGoBack
            onClicked: nState.back()
        }

        IconButton {
            id: menuBtn

            anchors.left: backBtn.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.narrow
            implicitWidth: 44
            implicitHeight: 36
            type: IconButton.Text
            icon: "menu"
            iconSize: 18
            onClicked: root.drawer = !root.drawer
        }

        StyledText {
            anchors.left: root.narrow ? menuBtn.right : backBtn.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: L10n.t("Configuración")
            font: Fluent.font(12)
        }
    }

    Row {
        anchors.right: parent.right
        z: 3

        CaptionButton {
            visible: root.win && Hooks.hasFunction("aero.minimize")
            icon: "remove"
            onClicked: Hooks.call("aero.minimize", [WindowFactory.toplevel()])
        }

        CaptionButton {
            visible: !!root.win
            icon: root.win?.maximized ? "filter_none" : "crop_square"
            iconSize: 13
            onClicked: root.toggleMaximized()
        }

        CaptionButton {
            visible: !root.win
            icon: "open_in_new"
            iconSize: 14
            onClicked: {
                WindowFactory.create(null, {}, "", nState);
                root.close();
            }
        }

        CaptionButton {
            icon: "close"
            danger: true
            onClicked: root.close()
        }
    }

    function toggleMaximized(): void {
        if (root.win)
            root.win.maximized = !root.win.maximized;
    }

    // --- Contenido
    Pages {
        anchors.left: parent.left
        anchors.leftMargin: root.narrow ? 0 : navPane.width
        anchors.right: parent.right
        anchors.top: titleBar.bottom
        anchors.bottom: parent.bottom

        nState: nState
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: titleBar.height
        visible: root.narrow && root.drawer
        onClicked: root.drawer = false
    }

    Rectangle {
        anchors.fill: navPane
        visible: root.narrow && navPane.x > -navPane.width
        color: Fluent.flyout
        border.width: 1
        border.color: Fluent.flyoutStroke
        topRightRadius: 8
        bottomRightRadius: 8
    }

    NavPane {
        id: navPane

        anchors.top: titleBar.bottom
        anchors.bottom: parent.bottom
        width: 320
        x: root.narrow && !root.drawer ? -width : 0
        nState: nState

        Behavior on x {
            enabled: root.narrow

            NumberAnimation {
                duration: Fluent.normal
                easing.type: Easing.OutCubic
            }
        }
    }

    component CaptionButton: Rectangle {
        id: caption

        property string icon
        property int iconSize: 15
        property bool danger

        signal clicked

        width: 46
        height: 32
        color: danger && captionMouse.containsMouse ? captionMouse.pressed ? "#c84031" : "#c42b1c" : captionMouse.pressed ? Fluent.pressed : captionMouse.containsMouse ? Fluent.hover : "transparent"

        MaterialIcon {
            anchors.centerIn: parent
            text: caption.icon
            size: caption.iconSize
            color: caption.danger && captionMouse.containsMouse ? "#ffffff" : Fluent.text
        }

        MouseArea {
            id: captionMouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: caption.clicked()
        }
    }
}
