pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtMultimedia
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Fotos de Windows 11: visor de imágenes y vídeos con tira de miniaturas, zoom, giro y recorte
AppWindow {
    id: win

    property string file: Quickshell.env("CAELESTIA_ABRIR") ?? ""
    readonly property string dir: file.replace(/\/[^/]*$/, "") || "/"
    readonly property string name: file.split("/").pop()
    readonly property bool video: /\.(mp4|mkv|webm|mov|avi|m4v|wmv|flv|mpe?g|ts|3gp)$/i.test(name)
    readonly property bool moving: /\.(gif|apng)$/i.test(name)
    readonly property bool still: file !== "" && !video && !moving
    readonly property int index: {
        files.count;
        return files.status === FolderListModel.Ready ? files.indexOf(url(file)) : -1;
    }
    property int stamp // sube al editar: obliga a volver a leer el archivo
    property bool full
    property bool details
    property bool cropping
    property bool slides
    property string error

    function url(path: string): url {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    function go(d: int): void {
        if (files.count < 2)
            return;
        cropping = false;
        file = files.get((index + d + files.count) % files.count, "filePath");
    }

    // Lo que cambia la foto se hace aparte y se sustituye al final
    function edit(...args): void {
        magick.exec(["sh", "-c", 'f=$1; shift; t=$(mktemp "$(dirname "$f")/.foto-XXXXXX.${f##*.}") && magick "$f" -auto-orient "$@" "$t" && chmod --reference="$f" "$t" && mv "$t" "$f" || { rm -f "$t"; exit 1; }', "_", file, ...args]);
    }

    icon: "caelestia-fotos"
    dark: true
    chrome: !full
    title: name || L10n.t("Fotos")
    implicitWidth: 1160
    implicitHeight: 760
    fullscreen: full
    onClosing: Qt.quit()
    onFileChanged: {
        error = "";
        view.reset();
    }
    Component.onCompleted: keys.forceActiveFocus()

    bar: Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 20
        text: win.name || L10n.t("Fotos")
        color: "#ffffff"
        font: Fluent.font(12)
        elide: Text.ElideMiddle
    }

    FolderListModel {
        id: files

        folder: win.file ? win.url(win.dir) : ""
        showDirs: false
        caseSensitive: false
        nameFilters: ["png", "jpg", "jpeg", "webp", "gif", "bmp", "avif", "heic", "heif", "jxl", "tif", "tiff", "svg", "ico", "apng", "mp4", "mkv", "webm", "mov", "avi", "m4v", "wmv", "flv", "mpg", "mpeg", "3gp"].map(e => `*.${e}`)
    }

    Process {
        id: magick

        onExited: code => {
            win.cropping = false;
            if (code === 0)
                win.stamp++;
            else
                win.error = L10n.t("No se pudo guardar el cambio");
        }
    }
    Process {
        id: trash

        property string next

        onExited: code => {
            if (code !== 0)
                win.error = L10n.t("No se pudo eliminar");
            else if (next)
                win.file = next;
            else
                Qt.quit();
        }
    }

    ContentDialog {
        id: ask

        title: L10n.t("¿Eliminar este archivo?")
        message: L10n.t("%1 irá a la papelera.").arg(win.name)
        acceptLabel: L10n.t("Eliminar")
        onAccepted: {
            const n = files.count > 1 ? files.get(win.index + 1 < files.count ? win.index + 1 : win.index - 1, "filePath") : "";
            trash.next = n;
            trash.exec(["gio", "trash", win.file]);
        }
        onOpenChanged: {
            if (!open)
                keys.forceActiveFocus();
        }
    }

    Timer {
        running: win.slides && !win.video
        interval: 4000
        repeat: true
        onTriggered: win.go(1)
    }

    Item {
        id: keys

        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            const ctrl = event.modifiers & Qt.ControlModifier;
            switch (event.key) {
            case Qt.Key_Right:
                return player.item && event.modifiers & Qt.ShiftModifier ? player.item.seek(5000) : win.go(1);
            case Qt.Key_Left:
                return player.item && event.modifiers & Qt.ShiftModifier ? player.item.seek(-5000) : win.go(-1);
            case Qt.Key_Delete:
                return ask.open = true;
            case Qt.Key_F11:
            case Qt.Key_F:
                return win.full = !win.full;
            case Qt.Key_F5:
                win.full = win.slides = true;
                return;
            case Qt.Key_Escape:
                if (win.cropping)
                    win.cropping = false;
                else if (win.full)
                    win.full = win.slides = false;
                else
                    Qt.quit();
                return;
            case Qt.Key_Space:
                return player.item ? player.item.toggle() : win.go(1);
            case Qt.Key_Plus:
                return view.zoomBy(1.25);
            case Qt.Key_Minus:
                return view.zoomBy(0.8);
            case Qt.Key_0:
                return view.reset();
            case Qt.Key_1:
                return view.actual();
            case Qt.Key_R:
                if (ctrl && win.still)
                    win.edit("-rotate", "90");
                return;
            case Qt.Key_C:
                if (ctrl)
                    copy.go();
                return;
            case Qt.Key_I:
                return win.details = !win.details;
            }
            event.accepted = false;
        }

        // --- Órdenes
        Row {
            id: tools

            anchors.horizontalCenter: parent.horizontalCenter
            y: win.full ? -50 : 0
            height: 48
            topPadding: 6
            spacing: 2
            visible: win.file !== "" && !win.cropping

            Act {
                icon: "crop"
                tip: L10n.t("Recortar")
                visible: win.still
                onClicked: {
                    view.reset();
                    win.cropping = true;
                }
            }
            Act {
                icon: "rotate_right"
                tip: L10n.t("Girar (Ctrl+R)")
                visible: win.still
                onClicked: win.edit("-rotate", "90")
            }
            Act {
                icon: "flip"
                tip: L10n.t("Voltear")
                visible: win.still
                onClicked: win.edit("-flop")
            }
            Act {
                icon: "delete"
                tip: L10n.t("Eliminar (Supr)")
                onClicked: ask.open = true
            }
            Act {
                icon: "content_copy"
                tip: L10n.t("Copiar (Ctrl+C)")
                visible: !win.video
                onClicked: copy.go()
            }
            Act {
                icon: "info"
                tip: L10n.t("Información (I)")
                on: win.details
                onClicked: win.details = !win.details
            }
            Act {
                icon: "slideshow"
                tip: L10n.t("Presentación (F5)")
                onClicked: win.full = win.slides = true
            }
            Act {
                id: more

                icon: "more_horiz"
                tip: L10n.t("Más")
                onClicked: menu.popup(more, 0, more.height, [
                    { text: L10n.t("Abrir con…"), icon: "open_in_new", run: () => apps.open = true },
                    { text: L10n.t("Abrir la carpeta"), icon: "folder", run: () => Quickshell.execDetached(["xdg-open", win.dir]) },
                    { text: L10n.t("Copiar como ruta"), icon: "link", run: () => Quickshell.execDetached(["wl-copy", "--", win.file]) },
                    { separator: true },
                    { text: L10n.t("Establecer como fondo"), icon: "wallpaper", enabled: win.still, run: () => Quickshell.execDetached(["caelestia", "wallpaper", "set", win.file]) }
                ])
            }
        }

        QtObject {
            id: copy

            function go(): void {
                Quickshell.execDetached(["sh", "-c", 'wl-copy -t "$(file -b --mime-type -- "$1")" <"$1"', "_", win.file]);
            }
        }

        // --- Foto o vídeo
        Item {
            id: view

            property real zoom: 1
            readonly property real fit: pic.status === Image.Ready && pic.implicitWidth > 0 ? Math.min(1, width / pic.implicitWidth, height / pic.implicitHeight) : 1
            readonly property var shown: win.moving ? gif : pic

            function reset(): void {
                zoom = 1;
                shown.x = Qt.binding(() => (view.width - view.shown.width) / 2);
                shown.y = Qt.binding(() => (view.height - view.shown.height) / 2);
            }

            // Acerca o aleja dejando quieto el punto bajo el puntero
            function zoomBy(k: real, cx = width / 2, cy = height / 2): void {
                const z = Math.max(1, Math.min(40, zoom * k));
                if (z === 1)
                    return reset();
                const f = z / zoom;
                const nx = cx - (cx - shown.x) * f;
                const ny = cy - (cy - shown.y) * f;
                zoom = z;
                shown.x = nx;
                shown.y = ny;
            }

            function actual(): void {
                zoomBy(1 / fit / zoom);
            }

            anchors.fill: parent
            anchors.topMargin: win.full ? 0 : 48
            anchors.bottomMargin: win.full ? 0 : 112
            anchors.rightMargin: win.details && !win.full ? 300 : 0
            clip: true

            Image {
                id: pic

                width: implicitWidth * view.fit * view.zoom
                height: implicitHeight * view.fit * view.zoom
                x: (view.width - width) / 2
                y: (view.height - height) / 2
                visible: win.still
                asynchronous: true
                autoTransform: true
                cache: false
                mipmap: true
                smooth: view.fit * view.zoom < 3 // muy de cerca se ven los píxeles
                source: win.still ? `${win.url(win.file)}?${win.stamp}` : ""
                onStatusChanged: {
                    if (status === Image.Error)
                        win.error = L10n.t("Este archivo está dañado o tiene un formato que no se puede abrir.");
                }
            }
            AnimatedImage {
                id: gif

                readonly property real fit: implicitWidth > 0 ? Math.min(1, view.width / implicitWidth, view.height / implicitHeight) : 1

                width: implicitWidth * fit * view.zoom
                height: implicitHeight * fit * view.zoom
                x: (view.width - width) / 2
                y: (view.height - height) / 2
                visible: win.moving
                source: win.moving ? win.url(win.file) : ""
            }
            MouseArea {
                anchors.fill: parent
                enabled: !win.video && !win.cropping
                acceptedButtons: Qt.LeftButton
                cursorShape: view.zoom > 1 ? pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor : Qt.ArrowCursor
                property point from
                onPressed: event => {
                    keys.forceActiveFocus();
                    from = Qt.point(event.x - view.shown.x, event.y - view.shown.y);
                }
                onPositionChanged: event => {
                    if (view.zoom <= 1)
                        return;
                    view.shown.x = event.x - from.x;
                    view.shown.y = event.y - from.y;
                }
                onDoubleClicked: event => view.zoom > 1 ? view.reset() : view.zoomBy(Math.max(2, 1 / view.fit), event.x, event.y)
                onWheel: event => view.zoomBy(event.angleDelta.y > 0 ? 1.2 : 1 / 1.2, event.x, event.y)
            }

            Loader {
                id: player

                anchors.fill: parent
                active: win.video
                sourceComponent: Movie {}
            }

            Crop {
                id: crop

                visible: win.cropping
                x: pic.x
                y: pic.y
                width: pic.width
                height: pic.height
            }

            Text {
                anchors.centerIn: parent
                width: Math.min(420, parent.width - 40)
                visible: win.error !== "" || win.file === ""
                text: win.error || L10n.t("Abre una foto o un vídeo desde el explorador")
                color: "#d0d0d0"
                font: Fluent.font(14)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }

            Arrow {
                icon: "chevron_left"
                x: 12
                onClicked: win.go(-1)
            }
            Arrow {
                icon: "chevron_right"
                x: parent.width - width - 12
                onClicked: win.go(1)
            }
            HoverHandler {
                id: over
            }
        }

        // --- Recorte: aceptar o cancelar
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            spacing: 8
            visible: win.cropping

            TextButton {
                text: L10n.t("Guardar recorte")
                onClicked: win.edit("-crop", crop.geometry(pic.implicitWidth / pic.width), "+repage")
            }
            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Cancelar")
                onClicked: win.cropping = false
            }
        }

        // --- Información
        Column {
            anchors.right: parent.right
            y: 60
            width: 280
            spacing: 14
            visible: win.details && !win.full

            Fact {
                name: L10n.t("Nombre")
                value: win.name
            }
            Fact {
                name: L10n.t("Dimensiones")
                value: win.video ? player.item?.size ?? "" : `${view.shown.implicitWidth} × ${view.shown.implicitHeight}`
            }
            Fact {
                name: L10n.t("Tamaño")
                value: win.index >= 0 ? Medidas.bytes(files.get(win.index, "fileSize")) : ""
            }
            Fact {
                name: L10n.t("Fecha")
                value: win.index >= 0 ? Medidas.dateTime(files.get(win.index, "fileModified").getTime()) : ""
            }
            Fact {
                name: L10n.t("Carpeta")
                value: Paths.shortenHome(win.dir)
            }
        }

        // --- Tira de miniaturas y zoom
        Item {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 112
            visible: !win.full

            ListView {
                id: strip

                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                width: Math.min(parent.width - 24, contentWidth)
                height: 60
                orientation: ListView.Horizontal
                spacing: 4
                model: files
                currentIndex: win.index
                highlightMoveDuration: 150
                preferredHighlightBegin: width / 2 - 30
                preferredHighlightEnd: width / 2 + 30
                highlightRangeMode: ListView.ApplyRange
                clip: true

                delegate: Rectangle {
                    id: thumb

                    required property int index
                    required property string filePath
                    required property string fileName
                    readonly property bool here: win.index === index

                    width: here ? 76 : 52
                    height: 56
                    radius: 4
                    color: "#2b2b2b"
                    border.width: here ? 2 : 0
                    border.color: Fluent.accent
                    clip: true

                    Behavior on width {
                        NumberAnimation {
                            duration: 120
                        }
                    }

                    Image {
                        anchors.fill: parent
                        anchors.margins: thumb.here ? 2 : 0
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.height: 96
                        source: /\.(mp4|mkv|webm|mov|avi|m4v|wmv|flv|mpe?g|3gp)$/i.test(thumb.fileName) ? "" : win.url(thumb.filePath)
                    }
                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: parent.children[0].source.toString() === ""
                        text: "movie"
                        size: 20
                        color: "#ffffff"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            win.cropping = false;
                            win.file = thumb.filePath;
                        }
                    }
                }
            }

            Text {
                x: 16
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                text: files.count > 0 && win.index >= 0 ? L10n.t("%1 de %2").arg(win.index + 1).arg(files.count) : ""
                color: "#c0c0c0"
                font: Fluent.font(12)
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                spacing: 2
                visible: !win.video

                Act {
                    icon: "remove"
                    tip: L10n.t("Alejar")
                    onClicked: view.zoomBy(0.8)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 48
                    horizontalAlignment: Text.AlignHCenter
                    text: `${Math.round((win.moving ? gif.fit : view.fit) * view.zoom * 100)}%`
                    color: "#ffffff"
                    font: Fluent.font(12)
                }
                Act {
                    icon: "add"
                    tip: L10n.t("Acercar")
                    onClicked: view.zoomBy(1.25)
                }
                Act {
                    icon: view.zoom > 1 ? "fit_screen" : "crop_free"
                    tip: view.zoom > 1 ? L10n.t("Ajustar a la ventana") : L10n.t("Tamaño real")
                    onClicked: view.zoom > 1 ? view.reset() : view.actual()
                }
                Act {
                    icon: "fullscreen"
                    tip: L10n.t("Pantalla completa (F11)")
                    onClicked: win.full = true
                }
            }
        }
    }

    ContextMenu {
        id: menu

        onClosed: keys.forceActiveFocus()
    }
    AppPicker {
        id: apps

        title: L10n.t("Abrir con…")
        acceptLabel: L10n.t("Abrir")
        onPicked: app => Quickshell.execDetached([...app.command, win.file])
    }

    component Act: IconButton {
        property string tip
        property bool on

        type: IconButton.Text
        iconSize: 18
        implicitWidth: 42
        implicitHeight: 36
        label.color: on ? Fluent.accent : "#ffffff"
        Accessible.name: tip

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height + 2
            z: 5
            visible: hint.hovered
            text: parent.tip
            color: "#ffffff"
            font: Fluent.font(11)
            style: Text.Outline
            styleColor: "#000000"
        }
        HoverHandler {
            id: hint
        }
    }

    component Arrow: MouseArea {
        id: arrow

        property string icon

        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        visible: files.count > 1 && over.hovered && !win.cropping
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: arrow.containsMouse ? Qt.rgba(0.25, 0.25, 0.25, 0.95) : Qt.rgba(0.16, 0.16, 0.16, 0.85)
        }
        MaterialIcon {
            anchors.centerIn: parent
            text: arrow.icon
            size: 22
            color: "#ffffff"
        }
    }

    component Fact: Column {
        id: fact

        property string name
        property string value

        width: 260
        spacing: 2

        Text {
            text: fact.name
            color: "#a0a0a0"
            font: Fluent.font(12)
        }
        TextEdit {
            width: parent.width
            text: fact.value
            color: "#ffffff"
            font: Fluent.font(14)
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.Wrap
        }
    }

    // Marco de recorte sobre la foto, en su misma escala
    component Crop: Item {
        id: c

        property rect r: Qt.rect(0, 0, 1, 1) // en tanto por uno

        function geometry(scale: real): string {
            const n = v => Math.round(v * scale);
            return `${n(r.width * width)}x${n(r.height * height)}+${n(r.x * width)}+${n(r.y * height)}`;
        }

        onVisibleChanged: r = Qt.rect(0, 0, 1, 1)

        Repeater {
            model: [[0, 0, 1, c.r.y], [0, c.r.y + c.r.height, 1, 1 - c.r.y - c.r.height], [0, c.r.y, c.r.x, c.r.height], [c.r.x + c.r.width, c.r.y, 1 - c.r.x - c.r.width, c.r.height]]

            Rectangle {
                required property var modelData

                x: modelData[0] * c.width
                y: modelData[1] * c.height
                width: modelData[2] * c.width
                height: modelData[3] * c.height
                color: Qt.rgba(0, 0, 0, 0.6)
            }
        }
        Rectangle {
            x: c.r.x * c.width
            y: c.r.y * c.height
            width: c.r.width * c.width
            height: c.r.height * c.height
            color: "transparent"
            border.width: 2
            border.color: "#ffffff"

            MouseArea {
                property point at

                anchors.fill: parent
                cursorShape: Qt.SizeAllCursor
                onPressed: e => at = mapToItem(c, e.x, e.y)
                onPositionChanged: e => {
                    const p = mapToItem(c, e.x, e.y);
                    c.r = Qt.rect(Math.max(0, Math.min(1 - c.r.width, c.r.x + (p.x - at.x) / c.width)), Math.max(0, Math.min(1 - c.r.height, c.r.y + (p.y - at.y) / c.height)), c.r.width, c.r.height);
                    at = p;
                }
            }
        }
        Repeater {
            model: [[0, 0], [1, 0], [0, 1], [1, 1]]

            Rectangle {
                id: grip

                required property var modelData

                x: (c.r.x + modelData[0] * c.r.width) * c.width - width / 2
                y: (c.r.y + modelData[1] * c.r.height) * c.height - height / 2
                width: 18
                height: 18
                radius: 9
                color: Fluent.accent
                border.width: 2
                border.color: "#ffffff"

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -8
                    cursorShape: grip.modelData[0] === grip.modelData[1] ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                    onPositionChanged: e => {
                        const p = mapToItem(c, e.x, e.y);
                        const px = Math.max(0, Math.min(1, p.x / c.width));
                        const py = Math.max(0, Math.min(1, p.y / c.height));
                        const x2 = c.r.x + c.r.width;
                        const y2 = c.r.y + c.r.height;
                        const l = grip.modelData[0] ? c.r.x : Math.min(px, x2 - 0.05);
                        const t = grip.modelData[1] ? c.r.y : Math.min(py, y2 - 0.05);
                        c.r = Qt.rect(l, t, (grip.modelData[0] ? Math.max(px, l + 0.05) : x2) - l, (grip.modelData[1] ? Math.max(py, t + 0.05) : y2) - t);
                    }
                }
            }
        }
    }

    component Movie: Item {
        id: movie

        readonly property string size: out.sourceRect.width > 0 ? `${out.sourceRect.width} × ${out.sourceRect.height}` : ""

        function toggle(): void {
            media.playbackState === MediaPlayer.PlayingState ? media.pause() : media.play();
        }

        function seek(ms: int): void {
            media.position = Math.max(0, Math.min(media.duration, media.position + ms));
        }

        function clock(ms: real): string {
            const s = Math.floor(ms / 1000);
            return `${s >= 3600 ? Math.floor(s / 3600) + ":" : ""}${String(Math.floor(s / 60) % 60).padStart(s >= 3600 ? 2 : 1, "0")}:${String(s % 60).padStart(2, "0")}`;
        }

        MediaPlayer {
            id: media

            source: win.video ? win.url(win.file) : ""
            videoOutput: out
            audioOutput: AudioOutput {
                id: sound

                volume: 1
            }
            onSourceChanged: play()
            Component.onCompleted: play()
            onErrorOccurred: (e, text) => win.error = text
            onMediaStatusChanged: {
                if (mediaStatus === MediaPlayer.EndOfMedia && win.slides)
                    win.go(1);
            }
        }
        VideoOutput {
            id: out

            anchors.fill: parent
        }
        MouseArea {
            anchors.fill: parent
            onClicked: movie.toggle()
            onDoubleClicked: win.full = !win.full
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            width: Math.min(parent.width - 40, 760)
            height: 48
            radius: 8
            color: Qt.rgba(0.13, 0.13, 0.13, 0.92)
            visible: over.hovered || media.playbackState !== MediaPlayer.PlayingState

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 14
                spacing: 8

                Act {
                    icon: media.playbackState === MediaPlayer.PlayingState ? "pause" : "play_arrow"
                    tip: ""
                    onClicked: movie.toggle()
                }
                Text {
                    text: movie.clock(media.position)
                    color: "#ffffff"
                    font: Fluent.font(12)
                }
                StyledSlider {
                    Layout.fillWidth: true
                    implicitHeight: 24
                    value: media.duration > 0 ? media.position / media.duration : 0
                    onInteraction: v => media.position = v * media.duration
                }
                Text {
                    text: movie.clock(media.duration)
                    color: "#ffffff"
                    font: Fluent.font(12)
                }
                Act {
                    icon: sound.muted ? "volume_off" : "volume_up"
                    tip: ""
                    onClicked: sound.muted = !sound.muted
                }
                StyledSlider {
                    Layout.preferredWidth: 90
                    implicitHeight: 24
                    value: sound.volume
                    onInteraction: v => sound.volume = v
                }
                Act {
                    icon: "fullscreen"
                    tip: ""
                    onClicked: win.full = !win.full
                }
            }
        }
    }
}
