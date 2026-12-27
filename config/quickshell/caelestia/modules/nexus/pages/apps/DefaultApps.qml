pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property var mimes: ({})

    // Los tipos de archivo van por xdg-mime; terminal y demás son ajustes del shell
    readonly property var kinds: [
        { icon: "public", label: "Navegador web", types: ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"] },
        { icon: "mail", label: "Correo electrónico", types: ["x-scheme-handler/mailto"] },
        { icon: "image", label: "Visor de fotos", types: ["image/png", "image/jpeg", "image/webp", "image/gif"] },
        { icon: "movie", label: "Reproductor de vídeo", types: ["video/mp4", "video/x-matroska", "video/webm"] },
        { icon: "picture_as_pdf", label: "Lector de PDF", types: ["application/pdf"] },
        { icon: "description", label: "Editor de texto", types: ["text/plain"] }
    ]

    function nameFor(command: var): string {
        const exe = (command[0] ?? "").split("/").pop();
        return DesktopEntries.applications.values.find(a => a.command.join(" ") === [...command].join(" "))?.name ?? [...command].join(" ") ?? exe;
    }

    title: "Aplicaciones predeterminadas"

    Process {
        id: query

        running: true
        command: ["sh", "-c", `for t in ${root.kinds.map(k => k.types[0]).join(" ")}; do printf '%s\t%s\n' "$t" "$(xdg-mime query default "$t" 2>/dev/null)"; done`]
        stdout: StdioCollector {
            onStreamFinished: root.mimes = text.trim().split("\n").reduce((o, l) => Object.assign(o, { [l.split("\t")[0]]: l.split("\t")[1] }), {})
        }
    }

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: "Para abrir archivos y enlaces"
        }

        Repeater {
            model: root.kinds

            Card {
                id: kind

                required property var modelData
                readonly property string file: root.mimes[modelData.types[0]] ?? ""
                readonly property var app: file ? DesktopEntries.byId(file.replace(/\.desktop$/, "")) : null

                icon: modelData.icon
                label: modelData.label
                subtext: app?.name ?? (file || "Sin elegir")
                clickable: true
                onClicked: {
                    picker.apply = a => Quickshell.execDetached(["xdg-mime", "default", `${a.id}.desktop`, ...modelData.types]);
                    picker.title = modelData.label;
                    picker.open = true;
                }
            }
        }

        SectionHeader {
            text: "Para el shell"
        }

        ShellApp {
            icon: "terminal"
            label: "Terminal"
            key: "terminal"
        }
        ShellApp {
            icon: "folder"
            label: "Explorador de archivos"
            key: "explorer"
        }
        ShellApp {
            icon: "play_circle"
            label: "Reproducción multimedia"
            key: "playback"
        }
        ShellApp {
            icon: "volume_up"
            label: "Mezclador de sonido"
            key: "audio"
        }
    }

    AppPicker {
        id: picker

        property var apply: null

        onPicked: app => {
            apply(app);
            refresh.start();
        }

        Timer {
            id: refresh

            interval: 400
            onTriggered: query.running = true
        }
    }

    component ShellApp: Card {
        id: row

        required property string key

        subtext: root.nameFor(GlobalConfig.general.apps[key])
        clickable: true
        onClicked: {
            picker.apply = a => GlobalConfig.general.apps[row.key] = a.command;
            picker.title = label;
            picker.open = true;
        }
    }
}
