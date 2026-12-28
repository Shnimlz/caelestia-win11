pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Models
import qs.modules.nexus.fluent
import qs.modules.win11

// Los cuadros de archivos del propio shell (guardar una captura, elegir el fondo) son los mismos que los de los
// programas. El de Caelestia aplica la transparencia del tema a todo su contenido: con poca opacidad no se veía nada.
LazyLoader {
    id: loader

    property string title: Tr.tr("Select a file")
    property list<string> initialDir
    property string initialName
    property list<string> nameFilters
    property int filters
    property bool save
    property string confirmLabel

    readonly property string dir: initialDir.join("/") || (initialDir.length ? "/" : "")
    readonly property list<string> globs: nameFilters.length ? nameFilters : [...(filters & FileSystemModel.Images ? ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp", "*.svg", "*.avif", "*.heic", "*.tiff", "*.jxl"] : []), ...(filters & FileSystemModel.Videos ? ["*.mp4", "*.mkv", "*.webm", "*.mov", "*.avi", "*.m4v"] : [])]

    signal accepted(path: string)
    signal rejected

    function open(): void {
        activeAsync = true;
    }

    function close(): void {
        rejected();
    }

    onAccepted: activeAsync = false
    onRejected: activeAsync = false

    FloatingWindow {
        id: win

        color: Fluent.mica
        title: loader.title
        implicitWidth: 940
        implicitHeight: 600
        minimumSize.width: 620
        minimumSize.height: 420
        contentItem.Tokens.screen: "Windows11"
        onVisibleChanged: {
            if (!visible)
                loader.rejected();
        }

        // Al guardar, la carpeta propuesta puede no existir todavía (Imágenes/Screenshots, por ejemplo)
        Process {
            id: folder

            running: true
            command: loader.save && loader.dir ? ["mkdir", "-p", "--", loader.dir] : ["true"]
        }

        Loader {
            anchors.fill: parent
            focus: true
            active: !folder.running
            sourceComponent: FilePickerView {
                win: win
                request: ({
                        modo: loader.save ? "guardar" : "abrir",
                        titulo: loader.title,
                        aceptar: loader.confirmLabel,
                        varios: false,
                        carpetas: false,
                        carpeta: loader.dir,
                        nombre: loader.initialName,
                        filtros: loader.globs.length ? [{ nombre: "", globs: loader.globs }] : [],
                        opciones: []
                    })
                onDone: paths => paths.length ? loader.accepted(paths[0]) : loader.rejected()
            }
        }
    }
}
