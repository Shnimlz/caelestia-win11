pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Programas de Windows con Proton: apagado hasta que se pide, y sin terminal
PageBase {
    id: root

    readonly property var s: data.value
    readonly property bool ready: !!s?.motor && !!s?.proton
    property bool waiting // se activará al terminar de instalar

    title: L10n.t("Programas de Windows")

    Datos {
        id: data

        script: "modules/nexus/exe.py"
        cmd: "estado"
    }

    Process {
        id: act

        function go(...args): void {
            exec([Quickshell.shellPath("modules/nexus/exe.py"), ...args]);
        }

        onExited: data.reload()
    }

    Connections {
        function onEnded(kind: string, ok: bool): void {
            if (kind === "instalar" && ok && root.waiting)
                act.go("activar");
            root.waiting = false;
            data.reload();
        }

        target: Paquetes
    }

    ContentDialog {
        id: need

        title: L10n.t("Hace falta instalar Proton")
        message: L10n.t("Es lo que usa Steam para abrir juegos de Windows. Se descargan unos 360 MB y ocupa 1,6 GB. El primer programa que abras descargará otros 700 MB.")
        acceptLabel: L10n.t("Instalar")
        onAccepted: {
            root.waiting = true;
            Paquetes.start("instalar", ["umu-launcher", "proton-cachyos-slr"]);
        }
    }

    ContentDialog {
        id: wipe

        title: L10n.t("¿Borrar el entorno de Windows?")
        message: L10n.t("Los programas de Windows que instalaste y lo que guardaron dentro van a la papelera. Tus documentos no se tocan.")
        acceptLabel: L10n.t("Borrar")
        accentCancel: true
        onAccepted: act.go("borrar-entorno")
    }

    PageColumn {
        page: root

        TransactionCard {
            kinds: ["instalar"]
        }

        ToggleRow {
            icon: "window"
            text: L10n.t("Abrir programas de Windows con un clic")
            subtext: L10n.t("Archivos .exe, .msi y .bat, desde el explorador y sin usar la terminal")
            checked: root.s?.activo ?? false
            disabled: root.s === null || act.running || Paquetes.running
            onToggled: {
                if (checked && !root.ready) {
                    checked = false;
                    need.open = true;
                } else
                    act.go(checked ? "activar" : "desactivar");
            }
        }

        InfoBar {
            visible: !!root.s && !root.s.activo && root.s.otra !== ""
            title: L10n.t("Ahora los abre %1").arg(root.s?.otra ?? "")
            message: L10n.t("Si lo activas, dejará de hacerlo. Al desactivarlo, vuelve a como estaba.")
        }

        InfoBar {
            Layout.topMargin: 4
            severity: "warning"
            title: L10n.t("Qué esperar")
            message: L10n.t("La mayoría de los programas y juegos funcionan, pero no todos. No lo hacen los que necesitan controladores propios ni los juegos con anticheat a nivel de kernel. Los programas de Windows pueden leer tus archivos, igual que en Windows.")
        }

        SectionHeader {
            visible: list.count > 0
            text: L10n.t("Instalados")
        }

        Repeater {
            id: list

            model: root.s?.programas ?? []

            Card {
                id: app

                required property var modelData

                image: modelData.icono.startsWith("/") ? `file://${modelData.icono}` : Quickshell.iconPath("application-x-executable")
                label: modelData.nombre
                subtext: modelData.existe ? Paths.shortenHome(modelData.exe) : L10n.t("Ya no está; se desinstaló")

                TextButton {
                    type: TextButton.Tonal
                    disabled: !app.modelData.existe
                    text: L10n.t("Abrir")
                    onClicked: Quickshell.execDetached([Quickshell.shellPath("modules/nexus/exe.py"), "ejecutar", app.modelData.exe, app.modelData.entorno])
                }
                TextButton {
                    type: TextButton.Tonal
                    text: L10n.t("Quitar de Inicio")
                    onClicked: act.go("olvidar", app.modelData.id)
                }
            }
        }

        SectionHeader {
            visible: root.ready
            text: L10n.t("Cómo se abren")
        }

        ChoiceRow {
            visible: root.ready
            icon: "deployed_code"
            label: L10n.t("Versión de Proton")
            subtext: L10n.t("Si un programa falla con una, prueba con otra. GE-Proton se descarga solo.")
            options: (root.s?.protones ?? []).map(p => ({ text: [p.nombre, p.version && !p.nombre.includes(p.version) ? `(${p.version})` : ""].filter(x => x).join(" "), value: p.ruta }))
            current: root.s?.usa
            onChosen: v => act.go("opcion", "proton", v)
        }
        Option {
            icon: "sports_esports"
            text: "GameMode"
            subtext: L10n.t("Da prioridad al programa y sube el procesador y la gráfica mientras está abierto (gamemoderun)")
            key: "gamemode"
            pack: "gamemode"
        }
        Option {
            icon: "monitoring"
            text: "MangoHud"
            subtext: L10n.t("Enseña los FPS, las temperaturas y el uso encima del juego")
            key: "mangohud"
            pack: "mangohud"
        }
        Option {
            icon: "fit_screen"
            text: L10n.t("Gamescope con FSR")
            subtext: L10n.t("A pantalla completa y reescalado: baja la resolución dentro del juego y se verá mejor que estirada")
            key: "gamescope"
            pack: "gamescope"
        }
        Option {
            icon: "layers"
            text: L10n.t("Wayland directo")
            subtext: L10n.t("Sin pasar por XWayland. Menos retraso, pero algunos programas no se llevan bien con él.")
            key: "wayland"
        }
        Option {
            icon: "history"
            text: L10n.t("Modo para gráficas antiguas (WineD3D)")
            subtext: L10n.t("Usa OpenGL en vez de Vulkan. Más lento; solo si la tuya no tiene Vulkan o el programa se ve mal.")
            key: "wined3d"
        }
        InfoRow {
            visible: (root.s?.wine ?? "") !== ""
            icon: "wine_bar"
            label: L10n.t("Wine del sistema")
            subtext: L10n.t("Lo usan otros programas; aquí manda Proton, que trae el suyo")
            value: root.s?.wine ?? ""
        }

        SectionHeader {
            visible: root.ready
            text: L10n.t("Herramientas")
        }

        Tool {
            icon: "delete"
            label: L10n.t("Desinstalar un programa de Windows")
            subtext: L10n.t("Abre «Agregar o quitar programas» de Wine")
            tool: "desinstalar"
        }
        Tool {
            icon: "tune"
            label: L10n.t("Compatibilidad")
            subtext: L10n.t("Versión de Windows, pantalla, bibliotecas y unidades")
            tool: "ajustes"
        }
        Tool {
            icon: "account_tree"
            label: L10n.t("Editor del Registro")
            tool: "registro"
        }
        Tool {
            icon: "power_settings_new"
            label: L10n.t("Cerrar todos los programas de Windows")
            subtext: L10n.t("Si alguno se quedó colgado")
            tool: "cerrar"
            action: L10n.t("Cerrar")
        }

        Expander {
            visible: root.ready
            icon: "article"
            label: L10n.t("Último registro")
            subtext: L10n.t("Lo que dijo el último programa que abriste, por si falla")
            onOpenChanged: {
                if (open)
                    log.reload();
            }

            FileView {
                id: log

                path: `${Paths.state}/windows.log`
                printErrors: false
            }
            CodeBlock {
                Layout.topMargin: 6
                indent: 58
                text: log.text().slice(-12000) || L10n.t("Todavía no hay nada")
            }
        }
        Card {
            visible: (root.s?.entornos ?? []).length > 0
            icon: "hard_drive"
            label: L10n.t("Entorno de Windows")
            subtext: L10n.t("Ocupa %1").arg(Medidas.gib(root.s?.ocupa ?? 0))

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Abrir carpeta")
                onClicked: Quickshell.execDetached(["xdg-open", `${Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"}/caelestia/windows/${root.s.entornos[0]}/drive_c`])
            }
            TextButton {
                type: TextButton.Tonal
                disabled: act.running
                text: L10n.t("Borrar")
                onClicked: wipe.open = true
            }
        }
    }

    component Option: ToggleRow {
        id: o

        property string key
        property string pack

        readonly property bool missing: pack !== "" && !(root.s?.hay[key] ?? true)

        visible: root.ready
        checked: root.s?.opciones[key] ?? false
        disabled: missing || act.running
        onToggled: act.go("opcion", key, checked ? "1" : "0")

        TextButton {
            parent: o.trailing
            visible: o.missing
            type: TextButton.Tonal
            text: L10n.t("Instalar")
            onClicked: Paquetes.start("instalar", [o.pack])
        }
    }

    component Tool: Card {
        id: t

        property string tool
        property string action: L10n.t("Abrir")

        visible: root.ready

        TextButton {
            type: TextButton.Tonal
            text: t.action
            onClicked: Quickshell.execDetached([Quickshell.shellPath("modules/nexus/exe.py"), "herramienta", t.tool])
        }
    }
}
