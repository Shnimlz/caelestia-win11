pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.nexus
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent
import qs.modules.win11

// Administrador de tareas de Windows 11: barra de título con búsqueda, panel de navegación y páginas
Item {
    id: root

    property var win: null // la ventana flotante
    property string page: prefs.startPage ?? "processes"
    readonly property var prefs: TaskManager.prefs
    readonly property var nics: nicData.value?.lista ?? []
    readonly property bool wide: prefs.navOpen ?? width > 980
    property int pendingDetail: -1
    property int pendingService: -1

    readonly property var pages: [
        { id: "processes", name: L10n.t("Procesos"), icon: "apps", src: "PageProcesses.qml" },
        { id: "performance", name: L10n.t("Rendimiento"), icon: "monitoring", src: "PagePerformance.qml" },
        { id: "history", name: L10n.t("Historial de aplicaciones"), icon: "history", src: "PageHistory.qml" },
        { id: "startup", name: L10n.t("Aplicaciones de arranque"), icon: "speed", src: "PageStartup.qml" },
        { id: "users", name: L10n.t("Usuarios"), icon: "group", src: "PageUsers.qml" },
        { id: "details", name: L10n.t("Detalles"), icon: "list", src: "PageDetails.qml" },
        { id: "services", name: L10n.t("Servicios"), icon: "extension", src: "PageServices.qml" },
        { id: "settings", name: L10n.t("Configuración"), icon: "settings", src: "PageSettings.qml" }
    ]

    signal close

    function setPref(key: string, value: var): void {
        TaskManager.setPref(key, value);
    }

    function resetViews(): void {
        for (const k of ["widths", "widthsDetails", "widthsServices", "hiddenColumns", "hiddenDetails", "sortBy", "descending", "engines"])
            setPref(k, undefined);
    }

    function go(id: string): void {
        if (pages.some(p => p.id === id))
            page = id;
    }

    function goDetails(pid: int): void {
        pendingDetail = pid;
        search.text = "";
        if (page === "details")
            settle();
        else
            page = "details";
    }

    function goService(pid: int): void {
        pendingService = pid;
        search.text = "";
        page = "services";
    }

    function settle(): void {
        if (pendingDetail >= 0 && page === "details")
            body.item?.show(pendingDetail);
        if (pendingService >= 0 && page === "services")
            body.item?.find(pendingService);
        pendingDetail = pendingService = -1;
    }

    function newTask(): void {
        RunDialog.show(true);
    }

    // El registro de un servicio, en el Visor de eventos
    function openLog(unit: string): void {
        WindowFactory.eventUnit = unit;
        WindowFactory.create(null, {}, "system/eventos");
    }

    function focusToplevel(t: var): void {
        if (Hooks.hasFunction("aero.activate"))
            Hooks.call("aero.activate", [t]);
        else
            t?.wayland?.activate();
        if (prefs.minimizeOnUse)
            Hooks.call("aero.minimize", [TaskManager.toplevel()]);
    }

    function showProperties(pid: int): void {
        props.pid = pid;
        propData.args = [String(pid)];
        propData.reload();
    }

    function toggleMaximized(): void {
        if (win)
            win.maximized = !win.maximized;
    }

    // Medidas y tipografía de Windows para los controles compartidos con Configuración
    Tokens.screen: "Windows11"

    implicitWidth: 1080
    implicitHeight: 720
    focus: true
    Keys.onPressed: event => {
        const ctrl = event.modifiers & Qt.ControlModifier;
        const alt = event.modifiers & Qt.AltModifier;
        const i = pages.findIndex(p => p.id === page);
        event.accepted = true;
        if (ctrl && event.key === Qt.Key_Tab)
            page = pages[(i + 1) % pages.length].id;
        else if (ctrl && event.key === Qt.Key_Backtab)
            page = pages[(i + pages.length - 1) % pages.length].id;
        else if (ctrl && event.key === Qt.Key_F)
            search.forceActiveFocus();
        else if (alt && event.key === Qt.Key_N)
            newTask();
        else if (event.key === Qt.Key_F5)
            Medidor.refresh();
        else if (event.key === Qt.Key_Escape && search.text)
            search.text = "";
        else
            event.accepted = false;
    }
    Component.onCompleted: Medidor.users++
    Component.onDestruction: Medidor.users--

    Mica {
        anchors.fill: parent
    }

    Datos {
        id: nicData

        cmd: "red"
    }

    // --- Barra de título
    MouseArea {
        id: titleBar

        width: parent.width
        height: 48
        onPressed: root.forceActiveFocus()
        onPositionChanged: {
            if (pressed)
                root.win?.startSystemMove();
        }
        onDoubleClicked: root.toggleMaximized()

        TaskIcon {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
        }

        StyledText {
            x: 44
            anchors.verticalCenter: parent.verticalCenter
            visible: root.width > 720
            text: L10n.t("Administrador de tareas")
            font: Fluent.font(12)
        }

        SearchBar {
            id: search

            anchors.centerIn: parent
            width: Math.min(360, root.width * 0.4)
            visible: !["performance", "settings"].includes(root.page)
            placeholderText: L10n.t("Escribe un nombre, un editor o un PID que buscar")
            Keys.onDownPressed: body.item?.forceActiveFocus()
        }
    }

    Row {
        anchors.right: parent.right
        z: 3

        CaptionButton {
            visible: Hooks.hasFunction("aero.minimize")
            icon: "remove"
            onClicked: Hooks.call("aero.minimize", [TaskManager.toplevel()])
        }
        CaptionButton {
            icon: root.win?.maximized ? "filter_none" : "crop_square"
            iconSize: 13
            onClicked: root.toggleMaximized()
        }
        CaptionButton {
            icon: "close"
            danger: true
            onClicked: root.close()
        }
    }

    // --- Navegación
    Item {
        id: nav

        anchors.top: titleBar.bottom
        anchors.bottom: parent.bottom
        width: root.wide ? 232 : 48

        Behavior on width {
            NumberAnimation {
                duration: Fluent.normal
                easing.type: Easing.OutCubic
            }
        }

        NavItem {
            icon: "menu"
            tip: root.wide ? L10n.t("Cerrar navegación") : L10n.t("Abrir navegación")
            width: 40
            onClicked: root.setPref("navOpen", !root.wide)
        }

        Column {
            y: 40

            Repeater {
                model: root.pages.slice(0, -1)

                NavItem {
                    required property var modelData

                    icon: modelData.icon
                    label: modelData.name
                    active: root.page === modelData.id
                    onClicked: root.page = modelData.id
                }
            }
        }

        NavItem {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            icon: "settings"
            label: L10n.t("Configuración")
            active: root.page === "settings"
            onClicked: root.page = "settings"
        }
    }

    // --- Página
    Rectangle {
        anchors.left: nav.right
        anchors.right: parent.right
        anchors.top: titleBar.bottom
        anchors.bottom: parent.bottom
        color: Fluent.light ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(0.227, 0.227, 0.227, 0.3)
        topLeftRadius: 8
        border.width: 1
        border.color: Fluent.cardStroke
        clip: true

        Loader {
            id: body

            anchors.fill: parent
            focus: true
            Component.onCompleted: load()
            onLoaded: {
                item.query = Qt.binding(() => search.visible ? search.text.trim() : "");
                item.forceActiveFocus();
                Qt.callLater(root.settle);
                enter.restart();
            }

            function load(): void {
                setSource(root.pages.find(p => p.id === root.page).src, { win: root });
            }

            Connections {
                function onPageChanged(): void {
                    body.load();
                }

                target: root
            }

            NumberAnimation {
                id: enter

                target: body.item
                property: "opacity"
                from: 0
                to: 1
                duration: Fluent.normal
            }
        }
    }

    Datos {
        id: propData

        auto: false
        script: "modules/taskmgr/datos.sh"
        cmd: "propiedades"
        onLoaded: props.open = true
    }

    ContentDialog {
        id: props

        property int pid
        readonly property var d: propData.value ?? ({})
        readonly property var rows: [
            ["PID", `${pid}   (${L10n.t("proceso padre:")} ${d.padre ?? "—"})`],
            [L10n.t("Ubicación:"), d.exe],
            [L10n.t("Línea de comandos:"), (d.cmd ?? "").slice(0, 600)],
            [L10n.t("Carpeta de trabajo:"), d.cwd],
            [L10n.t("Tamaño:"), d.size ? Medidor.bytes(d.size) : ""],
            [L10n.t("Paquete:"), d.pkg],
            [L10n.t("Servicio:"), d.unidad],
            [L10n.t("Usuario:"), Medidor.fixed[pid]?.u],
            [L10n.t("Iniciado:"), d.inicio ? new Date(d.inicio * 1000).toLocaleString(L10n.locale, Locale.ShortFormat) : ""]
        ].filter(r => r[1])

        dialogWidth: 560
        title: L10n.t("Propiedades de %1").arg(Medidor.fixed[pid]?.n ?? pid)
        acceptLabel: L10n.t("Aceptar")
        cancelLabel: L10n.t("Abrir la ubicación del archivo")
        onCancelled: Acciones.openLocation(d.exe ?? "")
        content: GridLayout {
            columns: 2
            columnSpacing: 16
            rowSpacing: 8

            Repeater {
                model: [].concat(...props.rows.map(r => [{ t: r[0], k: true }, { t: String(r[1]) }]))

                StyledText {
                    required property var modelData

                    Layout.fillWidth: !modelData.k
                    Layout.alignment: Qt.AlignTop
                    text: modelData.t
                    color: modelData.k ? Fluent.text2 : Fluent.text
                    font: Fluent.font(13)
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 6
                    elide: Text.ElideRight
                }
            }
        }
    }

    component NavItem: Item {
        id: navItem

        property string icon
        property string label
        property string tip: label
        property bool active

        signal clicked

        width: nav.width - 8
        height: 40

        Rectangle {
            x: 4
            y: 2
            width: parent.width - 4
            height: 36
            radius: Fluent.radius
            color: navMouse.pressed ? Fluent.pressed : navItem.active || navMouse.containsMouse ? Fluent.hover : "transparent"

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 16
                radius: 1.5
                visible: navItem.active
                color: Fluent.accent
            }

            MaterialIcon {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: navItem.icon
                size: 17
            }

            StyledText {
                x: 44
                width: parent.width - x - 6
                anchors.verticalCenter: parent.verticalCenter
                visible: root.wide && navItem.label
                text: navItem.label
                font: Fluent.font(13)
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: navMouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: navItem.clicked()
        }

        // Con el panel encogido, el nombre sale al lado
        Rectangle {
            anchors.left: parent.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.wide && navMouse.containsMouse && navItem.tip && !tipDelay.running
            z: 20
            width: tipText.implicitWidth + 18
            height: 30
            radius: 4
            color: Fluent.flyout
            border.width: 1
            border.color: Fluent.flyoutStroke

            StyledText {
                id: tipText

                anchors.centerIn: parent
                text: navItem.tip
                font: Fluent.font(12)
            }
        }

        Timer {
            id: tipDelay

            interval: 400
            running: navMouse.containsMouse
        }

        z: navMouse.containsMouse ? 5 : 0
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
