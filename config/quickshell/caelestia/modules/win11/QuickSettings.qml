pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.Services
import Caelestia.State
import qs.services
import qs.utils
import qs.modules.nexus
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Configuración rápida de Windows 11 (Win+A): botones, brillo, volumen y salida de sonido
Singleton {
    id: root

    property bool open
    property bool alive
    property string view: "main" // main | network | sound | bluetooth
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]

    function toggle(page = "main"): void {
        if (open && view === page) {
            open = false;
            return;
        }
        const st = ShellState.forActive();
        if (st)
            st.launcher = st.sidebar = st.utilities = false;
        view = page;
        open = true;
    }

    function settings(page: string): void {
        open = false;
        WindowFactory.create(null, {}, page);
    }

    onOpenChanged: {
        if (open)
            alive = true;
        else
            gone.restart();
    }

    Timer {
        id: gone

        interval: 180
        onTriggered: root.alive = root.open
    }

    LazyLoader {
        active: root.alive

        Flyout {
            id: win

            readonly property Brightness.Monitor monitor: Brightness.getMonitorForScreen(root.screen)

            screen: root.screen
            open: root.open
            onDismissed: root.open = false
            onKeyPressed: event => {
                if (event.key !== Qt.Key_Escape)
                    return;
                if (root.view === "main")
                    root.open = false;
                else
                    root.view = "main";
            }

            RectangularShadow {
                anchors.fill: card
                radius: 8
                blur: 32
                offset.y: 8
                opacity: card.opacity
                color: Qt.rgba(0, 0, 0, 0.45)
                transform: rise
            }

            Translate {
                id: rise

                property bool settled

                y: root.open && settled ? 0 : 60
                Component.onCompleted: settled = true

                Behavior on y {
                    NumberAnimation {
                        duration: root.open ? 240 : 150
                        easing.type: root.open ? Easing.OutCubic : Easing.InCubic
                    }
                }
            }

            Rectangle {
                id: card

                x: parent.width - width - 12
                y: parent.height - 60 - height
                width: 360
                height: body.height + foot.height
                radius: 8
                color: Fluent.flyout
                border.width: 1
                border.color: Fluent.flyoutStroke
                clip: true
                opacity: root.open && rise.settled ? 1 : 0
                transform: rise

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }
                Behavior on height {
                    enabled: rise.y === 0

                    NumberAnimation {
                        duration: Fluent.slow
                        easing.type: Easing.OutCubic
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                Loader {
                    id: body

                    width: parent.width
                    height: item?.implicitHeight ?? 0
                    sourceComponent: ({ network: netView, sound: soundView, bluetooth: btView })[root.view] ?? mainView
                }

                // --- Pie: batería o modo de energía, y el engranaje
                Rectangle {
                    id: foot

                    anchors.bottom: parent.bottom
                    x: 1
                    width: parent.width - 2
                    height: 48
                    bottomLeftRadius: 7
                    bottomRightRadius: 7
                    color: Fluent.light ? Qt.rgba(0, 0, 0, 0.03) : Qt.rgba(0, 0, 0, 0.16)

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Fluent.divider
                    }

                    IconTextButton {
                        readonly property UPowerDevice battery: UPower.displayDevice

                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        type: ButtonBase.Text
                        font: Fluent.font(12)
                        icon: battery?.isLaptopBattery ? Icons.getBatteryIcon(battery.percentage, !UPower.onBattery) : PowerProfiles.profile === PowerProfile.PowerSaver ? "energy_savings_leaf" : PowerProfiles.profile === PowerProfile.Performance ? "rocket_launch" : "balance"
                        text: battery?.isLaptopBattery ? `${Math.round(battery.percentage * 100)}%` : PowerProfiles.profile === PowerProfile.PowerSaver ? L10n.t("Ahorro de energía") : PowerProfiles.profile === PowerProfile.Performance ? L10n.t("Máximo rendimiento") : L10n.t("Equilibrado")
                        onClicked: root.settings("system/energia")
                    }

                    IconButton {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: 40
                        implicitHeight: 34
                        type: ButtonBase.Text
                        icon: "settings"
                        iconSize: 17
                        onClicked: root.settings("home")
                    }
                }
            }

            Component {
                id: mainView

                Column {
                    topPadding: 20
                    bottomPadding: 16
                    spacing: 18

                    Grid {
                        x: 24
                        columns: 3
                        columnSpacing: 12
                        rowSpacing: 16

                        Tile {
                            icon: Net.icon
                            label: Net.online ? Net.name : L10n.t("Red")
                            on: Net.online
                            onClicked: root.view = "network"
                            onMore: root.view = "network"
                            hasMore: true
                        }
                        Tile {
                            icon: Bluetooth.defaultAdapter?.enabled ? "bluetooth" : "bluetooth_disabled"
                            label: L10n.t("Bluetooth")
                            enabled: !!Bluetooth.defaultAdapter
                            on: Bluetooth.defaultAdapter?.enabled ?? false
                            hasMore: true
                            onClicked: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                            onMore: root.view = "bluetooth"
                        }
                        Tile {
                            icon: "nightlight"
                            label: L10n.t("Luz nocturna")
                            on: HyprSettings.get("screen.night", false)
                            onClicked: HyprSettings.set("screen.night", !on)
                        }
                        Tile {
                            icon: "do_not_disturb_on"
                            label: L10n.t("No molestar")
                            on: PersistentState.doNotDisturb
                            onClicked: PersistentState.doNotDisturb = !PersistentState.doNotDisturb
                        }
                        Tile {
                            icon: "coffee"
                            label: L10n.t("Mantener activo")
                            on: RuntimeState.inhibitIdle
                            onClicked: RuntimeState.inhibitIdle = !RuntimeState.inhibitIdle
                        }
                        Tile {
                            icon: "sports_esports"
                            label: L10n.t("Modo de juego")
                            on: RuntimeState.gameMode
                            onClicked: RuntimeState.gameMode = !RuntimeState.gameMode
                        }
                        Tile {
                            icon: Recorder.running ? "stop_circle" : "screen_record"
                            label: Recorder.running ? L10n.t("Detener grabación") : L10n.t("Grabar pantalla")
                            on: Recorder.running
                            enabled: !Recorder.starting
                            onClicked: {
                                if (Recorder.running) {
                                    Recorder.stopRecording();
                                } else {
                                    root.open = false;
                                    Recorder.startRecording(false, true);
                                }
                            }
                        }
                        Tile {
                            icon: "screenshot_region"
                            label: L10n.t("Recorte")
                            onClicked: {
                                root.open = false;
                                snip.start();
                            }
                        }
                        Tile {
                            icon: "accessibility_new"
                            label: L10n.t("Accesibilidad")
                            hasMore: true
                            onClicked: root.settings("accessibility")
                            onMore: root.settings("accessibility")
                        }
                    }

                    Column {
                        x: 12
                        width: parent.width - 24
                        spacing: 4

                        Bar {
                            visible: !!win.monitor
                            icon: "brightness_6"
                            value: win.monitor?.brightness ?? 0
                            onMoved: v => win.monitor?.setBrightness(Math.max(0.01, v))
                        }
                        Bar {
                            icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                            value: Audio.volume / GlobalConfig.services.maxVolume
                            hasMore: true
                            onMoved: v => Audio.setVolume(v * GlobalConfig.services.maxVolume)
                            onIconClicked: Audio.toggleMuted()
                            onMore: root.view = "sound"
                        }
                    }
                }
            }

            Component {
                id: netView

                Sub {
                    title: L10n.t("Red e Internet")

                    Choice {
                        icon: Net.icon
                        label: Net.online ? Net.name : L10n.t("Sin conexión")
                        detail: Net.online ? L10n.t("Conectado") : ""
                        chosen: Net.online
                        onClicked: root.settings("network")
                    }
                    Repeater {
                        model: ScriptModel {
                            values: Nmcli.wifiEnabled ? [...Nmcli.networks].filter(n => !n.active && n.ssid).sort((a, b) => b.strength - a.strength).slice(0, 6) : []
                        }

                        Choice {
                            required property var modelData

                            icon: Icons.getNetworkIcon(modelData.strength)
                            label: modelData.ssid
                            detail: modelData.isSecure ? L10n.t("Protegida") : L10n.t("Abierta")
                            // Sin contraseña guardada hay que escribirla, y eso se hace en Configuración
                            onClicked: !modelData.isSecure || Nmcli.hasSavedProfile(modelData.ssid) ? Nmcli.connectToNetwork(modelData.ssid, "", modelData.bssid, null) : root.settings("network/red.wifi")
                        }
                    }

                    LinkRow {
                        text: L10n.t("Más opciones de red")
                        onClicked: root.settings("network")
                    }
                }
            }

            Component {
                id: soundView

                Sub {
                    title: L10n.t("Salida de sonido")

                    Bar {
                        icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                        value: Audio.volume / GlobalConfig.services.maxVolume
                        onMoved: v => Audio.setVolume(v * GlobalConfig.services.maxVolume)
                        onIconClicked: Audio.toggleMuted()
                    }

                    Repeater {
                        model: ScriptModel {
                            values: [...Audio.sinks]
                        }

                        Choice {
                            required property var modelData

                            icon: /head|buds|auric/i.test(modelData.description) || modelData.name.startsWith("bluez") ? "headphones" : /hdmi|displayport/i.test(modelData.description) ? "tv" : "speaker"
                            label: modelData.description || modelData.name
                            chosen: modelData.id === Audio.sink?.id
                            onClicked: Audio.setAudioSink(modelData)
                        }
                    }

                    LinkRow {
                        text: L10n.t("Más opciones de volumen")
                        onClicked: root.settings("system/sonido")
                    }
                }
            }

            Component {
                id: btView

                Sub {
                    title: L10n.t("Bluetooth")

                    StyledText {
                        x: 16
                        height: 40
                        verticalAlignment: Text.AlignVCenter
                        visible: !Bluetooth.defaultAdapter?.enabled || Bluetooth.devices.values.filter(d => d.paired).length === 0
                        text: Bluetooth.defaultAdapter?.enabled ? L10n.t("No hay dispositivos emparejados") : L10n.t("Bluetooth está desactivado")
                        color: Fluent.text2
                    }

                    Repeater {
                        model: ScriptModel {
                            values: Bluetooth.defaultAdapter?.enabled ? Bluetooth.devices.values.filter(d => d.paired).sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name)) : []
                        }

                        Choice {
                            required property BluetoothDevice modelData

                            icon: Icons.getBluetoothIcon(modelData.icon ?? "")
                            label: modelData.name
                            detail: modelData.state === BluetoothDeviceState.Connecting ? L10n.t("Conectando…") : modelData.connected ? modelData.batteryAvailable ? L10n.t("Conectado, batería %1").arg(`${Math.round(modelData.battery * 100)}%`) : L10n.t("Conectado") : L10n.t("No conectado")
                            chosen: modelData.connected
                            onClicked: modelData.connected = !modelData.connected
                        }
                    }

                    LinkRow {
                        text: L10n.t("Más opciones de Bluetooth")
                        onClicked: root.settings("devices")
                    }
                }
            }
        }
    }

    // Deja que el panel desaparezca antes de capturar
    Timer {
        id: snip

        interval: 260
        onTriggered: Quickshell.execDetached(["caelestia", "screenshot", "region", "-e"])
    }

    component Tile: Item {
        id: tile

        property string icon
        property string label
        property bool on
        property bool hasMore

        signal clicked
        signal more

        width: 96
        height: 72
        opacity: enabled ? 1 : 0.45

        Rectangle {
            id: face

            width: parent.width
            height: 48
            radius: 4
            color: {
                const over = main.containsMouse || side.containsMouse;
                if (tile.on)
                    return main.pressed ? Fluent.accentPressed : over ? Fluent.accentHover : Fluent.accent;
                return main.pressed ? Fluent.controlPressed : over ? Fluent.controlHover : Fluent.control;
            }
            border.width: 1
            border.color: tile.on ? Qt.rgba(1, 1, 1, 0.08) : Fluent.controlStroke

            Behavior on color {
                ColorAnimation {
                    duration: Fluent.fast
                }
            }

            MaterialIcon {
                x: (parent.width - (tile.hasMore ? 34 : 0) - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                text: tile.icon
                size: 19
                color: tile.on ? Fluent.onAccent : Fluent.text
            }

            MouseArea {
                id: main

                anchors.fill: parent
                anchors.rightMargin: tile.hasMore ? 34 : 0
                hoverEnabled: true
                onClicked: tile.clicked()
            }

            Item {
                anchors.right: parent.right
                width: 34
                height: parent.height
                visible: tile.hasMore

                Rectangle {
                    width: 1
                    height: parent.height
                    color: tile.on ? Qt.rgba(0, 0, 0, 0.2) : Fluent.controlStroke
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    text: "chevron_right"
                    size: 15
                    color: tile.on ? Fluent.onAccent : Fluent.text2
                }
                MouseArea {
                    id: side

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: tile.more()
                }
            }
        }

        StyledText {
            anchors.bottom: parent.bottom
            width: parent.width
            text: tile.label
            horizontalAlignment: Text.AlignHCenter
            font: Fluent.font(12)
            elide: Text.ElideRight
        }
    }

    component Bar: Item {
        id: bar

        property string icon
        property real value
        property bool hasMore

        signal moved(v: real)
        signal iconClicked
        signal more

        width: parent.width
        height: 44

        IconButton {
            id: barIcon

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 40
            implicitHeight: 36
            type: ButtonBase.Text
            icon: bar.icon
            iconSize: 18
            onClicked: bar.iconClicked()
        }

        StyledSlider {
            anchors.left: barIcon.right
            anchors.leftMargin: 4
            anchors.right: parent.right
            anchors.rightMargin: 44
            anchors.verticalCenter: parent.verticalCenter
            value: bar.value
            onInteraction: v => bar.moved(v)

            WheelHandler {
                onWheel: event => bar.moved(Math.max(0, Math.min(1, bar.value + (event.angleDelta.y > 0 ? 0.02 : -0.02))))
            }
        }

        IconButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.hasMore
            implicitWidth: 40
            implicitHeight: 36
            type: ButtonBase.Text
            icon: "speaker_group"
            iconSize: 17
            onClicked: bar.more()
        }
    }

    component Sub: Column {
        property string title
        default property alias rows: list.data

        topPadding: 10
        bottomPadding: 10

        Item {
            width: parent.width
            height: 44

            IconButton {
                id: backBtn

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 36
                implicitHeight: 34
                type: ButtonBase.Text
                icon: "arrow_back"
                iconSize: 17
                onClicked: root.view = "main"
            }
            StyledText {
                anchors.left: backBtn.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: parent.parent.title
                font: Fluent.font(14, Font.DemiBold)
            }
        }

        Column {
            id: list

            width: parent.width
        }
    }

    component Choice: Item {
        id: choice

        property string icon
        property string label
        property string detail
        property bool chosen

        signal clicked

        width: parent?.width ?? 0
        height: detail ? 56 : 44

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            radius: 4
            color: choiceMouse.pressed ? Fluent.pressed : choiceMouse.containsMouse || choice.chosen ? Fluent.hover : "transparent"

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 16
                radius: 1.5
                visible: choice.chosen
                color: Fluent.accent
            }
            MaterialIcon {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                text: choice.icon
                size: 18
            }
            Column {
                x: 46
                width: parent.width - x - 10
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: choice.label
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    visible: !!choice.detail
                    text: choice.detail
                    color: Fluent.text2
                    font: Fluent.font(12)
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: choiceMouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: choice.clicked()
        }
    }

    component LinkRow: Item {
        id: link

        property string text

        signal clicked

        width: parent?.width ?? 0
        height: 40

        StyledText {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: link.text
            color: linkMouse.containsMouse ? Fluent.text2 : Fluent.accent
            font: Fluent.font(13)
        }
        MouseArea {
            id: linkMouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: link.clicked()
        }
    }
}
