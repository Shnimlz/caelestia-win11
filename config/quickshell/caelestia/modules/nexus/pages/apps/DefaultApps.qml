pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Caelestia.Config
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Con qué se abre cada cosa: por categoría, por tipo de archivo y lo que usa el propio shell
PageBase {
    id: root

    readonly property var kinds: [
        { key: "navegador", icon: "public", label: L10n.t("Navegador web") },
        { key: "carpetas", icon: "folder", label: L10n.t("Explorador de archivos") },
        { key: "correo", icon: "mail", label: L10n.t("Correo electrónico") },
        { key: "fotos", icon: "image", label: L10n.t("Visor de fotos") },
        { key: "video", icon: "movie", label: L10n.t("Reproductor de vídeo") },
        { key: "musica", icon: "music_note", label: L10n.t("Reproductor de música") },
        { key: "pdf", icon: "picture_as_pdf", label: L10n.t("Lector de PDF") },
        { key: "documentos", icon: "description", label: L10n.t("Documentos de texto con formato") },
        { key: "hojas", icon: "table", label: L10n.t("Hojas de cálculo") },
        { key: "presentaciones", icon: "co_present", label: L10n.t("Presentaciones") },
        { key: "texto", icon: "edit_note", label: L10n.t("Editor de texto") },
        { key: "comprimidos", icon: "folder_zip", label: L10n.t("Archivos comprimidos") },
        { key: "torrents", icon: "downloading", label: L10n.t("Torrents") }
    ]
    property string query
    property int limit: 12
    readonly property var types: {
        const q = query.trim().toLowerCase().replace(/^\*?\./, "");
        return (all.value ?? []).filter(t => !q || t.ext.some(e => e.slice(1).startsWith(q)) || t.nombre.toLowerCase().includes(q));
    }

    function nameFor(command: var): string {
        return DesktopEntries.applications.values.find(a => a.command.join(" ") === [...command].join(" "))?.name ?? [...command].join(" ");
    }

    function choose(label: string, what: string, current: string): void {
        picker.title = L10n.t("Abrir con: %1").arg(label);
        picker.what = what;
        picker.key = "";
        picker.current = current;
        picker.open = true;
        picker.load(what);
    }

    title: L10n.t("Aplicaciones predeterminadas")

    Datos {
        id: data

        script: "modules/nexus/predeterminadas.py"
        cmd: "lista"
    }
    Datos {
        id: all

        script: "modules/nexus/predeterminadas.py"
        cmd: "tipos"
    }

    Process {
        id: act

        function go(...args): void {
            exec([Quickshell.shellPath("modules/nexus/predeterminadas.py"), ...args]);
        }

        onExited: {
            data.reload();
            all.reload();
        }
    }

    AppPicker {
        id: picker

        property string what // categoría o tipo de archivo
        property string key // ajuste del shell

        function load(kind: string): void {
            suggest.args = kind.includes("/") ? [kind] : ({ navegador: ["x-scheme-handler/https"], carpetas: ["inode/directory"], correo: ["x-scheme-handler/mailto"], fotos: ["image/png"], video: ["video/mp4", "video/x-matroska"], musica: ["audio/mpeg", "audio/flac"], pdf: ["application/pdf"], documentos: ["application/vnd.oasis.opendocument.text", "application/msword"], hojas: ["application/vnd.ms-excel"], presentaciones: ["application/vnd.ms-powerpoint"], texto: ["text/plain"], comprimidos: ["application/zip"], torrents: ["application/x-bittorrent"] })[kind] ?? [];
            suggest.value = null;
            suggest.reload();
        }

        suggested: what ? (suggest.value ?? []).map(a => a.id.replace(/\.desktop$/, "")) : []
        onPicked: app => {
            if (key) {
                GlobalConfig.general.apps[key] = app.command;
                return;
            }
            act.go("poner", `${app.id}.desktop`, what);
            if (what === "carpetas") // la tecla Win+E y los botones del shell
                GlobalConfig.general.apps.explorer = app.command;
        }

        Datos {
            id: suggest

            auto: false
            script: "modules/nexus/predeterminadas.py"
            cmd: "apps"
        }
    }

    ContentDialog {
        id: reset

        title: L10n.t("¿Restablecer las aplicaciones predeterminadas?")
        message: L10n.t("Cada archivo se abrirá con lo que venga por defecto en el sistema. Lo que habías elegido se guarda al lado, en ~/.config.")
        acceptLabel: L10n.t("Restablecer")
        accentCancel: true
        onAccepted: act.go("restablecer")
    }

    PageColumn {
        page: root

        SectionHeader {
            first: true
            text: L10n.t("Por tipo de archivo")
        }

        SearchBar {
            Layout.preferredWidth: 360
            Layout.bottomMargin: 6
            placeholderText: L10n.t("Escribe una extensión, como .pdf o .docx")
            onTextChanged: {
                root.query = text;
                root.limit = 12;
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "mime"
                values: root.query.trim() ? root.types.slice(0, root.limit) : []
            }

            Card {
                required property var modelData

                image: Quickshell.iconPath(modelData.app?.icono ?? "", "text-x-generic")
                label: `${modelData.ext.join(", ")}  —  ${modelData.nombre}`
                subtext: modelData.app?.nombre ?? L10n.t("Elegir una aplicación")
                clickable: true
                onClicked: root.choose(modelData.ext[0], modelData.mime, modelData.app?.id ?? "")
            }
        }
        StyledText {
            visible: root.query.trim() !== "" && root.types.length === 0 && all.value !== null
            text: L10n.t("No hay resultados para «%1»").arg(root.query)
            color: Fluent.text2
        }
        TextButton {
            visible: root.query.trim() !== "" && root.types.length > root.limit
            type: TextButton.Tonal
            text: L10n.t("Mostrar más (%1)").arg(root.types.length - root.limit)
            onClicked: root.limit += 30
        }

        SectionHeader {
            text: L10n.t("Por categoría")
        }

        Repeater {
            model: root.kinds

            Card {
                required property var modelData
                readonly property var app: data.value?.[modelData.key] ?? null

                icon: modelData.icon
                label: modelData.label
                subtext: app?.nombre ?? (data.value === null ? "" : L10n.t("Sin elegir"))
                clickable: true
                onClicked: root.choose(modelData.label, modelData.key, app?.id ?? "")

                IconImage {
                    visible: parent && source.toString() !== ""
                    implicitSize: 24
                    asynchronous: true
                    source: parent && data.value?.[modelData.key]?.icono ? Quickshell.iconPath(data.value[modelData.key].icono, true) : ""
                }
            }
        }

        SectionHeader {
            text: L10n.t("Para el shell")
        }

        ShellApp {
            icon: "terminal"
            label: L10n.t("Terminal")
            key: "terminal"
        }
        ShellApp {
            icon: "play_circle"
            label: L10n.t("Reproducción multimedia")
            key: "playback"
        }
        ShellApp {
            icon: "volume_up"
            label: L10n.t("Mezclador de sonido")
            key: "audio"
        }

        SectionHeader {
            text: L10n.t("Más opciones")
        }

        ToggleRow {
            icon: "file_open"
            text: L10n.t("Cuadros de abrir y guardar de Windows 11")
            subtext: L10n.t("El que sale cuando un programa te pide un archivo. Apagado, usa el de GTK.")
            checked: chooser.value?.activo ?? false
            disabled: chooser.value === null || toggle.running
            onToggled: toggle.exec([Quickshell.shellPath("modules/nexus/selector.py"), checked ? "activar" : "desactivar"])

            Datos {
                id: chooser

                script: "modules/nexus/selector.py"
                cmd: "estado"
            }
            Process {
                id: toggle

                onExited: chooser.reload()
            }
        }
        Card {
            icon: "restart_alt"
            label: L10n.t("Restablecer las aplicaciones predeterminadas")

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Restablecer")
                onClicked: reset.open = true
            }
        }
    }

    component ShellApp: Card {
        id: row

        required property string key

        subtext: root.nameFor(GlobalConfig.general.apps[key])
        clickable: true
        onClicked: {
            picker.what = "";
            picker.key = key;
            picker.current = "";
            picker.title = label;
            picker.open = true;
        }
    }
}
