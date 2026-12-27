pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.launcher.services
import qs.modules.nexus
import qs.modules.taskmgr

// Entiende lo que se escribe en Ejecutar: programas, carpetas, archivos, direcciones de Internet, nombres de
// aplicaciones y las órdenes de siempre de Windows (`calc`, `control`, `%temp%`, `ms-settings:display`…)
Singleton {
    id: root

    property var history: []
    readonly property string home: Quickshell.env("HOME")
    readonly property string script: Quickshell.shellPath("modules/win11/ejecutar.sh")

    signal launched
    signal failed(text: string)

    function settings(page: string): void {
        WindowFactory.create(null, {}, page);
    }

    // Órdenes de Windows → lo que hace lo mismo aquí
    readonly property var windows: ({
            "taskmgr": () => TaskManager.show(),
            "resmon": () => TaskManager.show("performance"),
            "perfmon": () => TaskManager.show("performance"),
            "services.msc": () => TaskManager.show("services"),
            "msconfig": () => TaskManager.show("startup"),
            "control": () => settings("home"),
            "winver": () => settings("system/acerca"),
            "msinfo32": () => settings("system/acerca"),
            "sysdm.cpl": () => settings("system/acerca"),
            "devmgmt.msc": () => settings("devices/dispositivos"),
            "diskmgmt.msc": () => settings("system/almacenamiento"),
            "compmgmt.msc": () => TaskManager.show("services"),
            "eventvwr": () => settings("system/eventos"),
            "eventvwr.msc": () => settings("system/eventos"),
            "ncpa.cpl": () => settings("network/red.estado"),
            "firewall.cpl": () => settings("privacy/seg.linux"),
            "appwiz.cpl": () => settings("apps/apps.instaladas"),
            "desk.cpl": () => settings("system/pantalla"),
            "main.cpl": () => settings("devices/raton"),
            "mmsys.cpl": () => settings("system/sonido"),
            "timedate.cpl": () => settings("language/hora.fecha"),
            "intl.cpl": () => settings("language/hora.region"),
            "powercfg.cpl": () => settings("system/energia"),
            "bthprops.cpl": () => settings("devices"),
            "netplwiz": () => settings("accounts/cuenta.usuarios"),
            "cleanmgr": () => settings("system/almacenamiento"),
            "explorer": () => open(home),
            "cmd": () => terminal(),
            "powershell": () => terminal(),
            "pwsh": () => terminal(),
            "wt": () => terminal(),
            "logoff": () => Sesion.run(Config.session.commands.logout),
            "calc": () => app(["org.gnome.Calculator", "org.kde.kcalc", "galculator", "qalculate-gtk", "qalculate-qt"], "calculadora"),
            "notepad": () => app(["org.gnome.TextEditor", "org.kde.kwrite", "org.kde.kate", "mousepad", "org.xfce.mousepad", "gedit", "micro"], "editor"),
            "mspaint": () => app(["org.kde.kolourpaint", "com.github.PintaProject.Pinta", "pinta", "gimp", "krita"], "paint"),
            "osk": () => settings("accessibility"),
            "charmap": () => settings("wallpaper/fuentes")
        })

    readonly property var pages: ({
            "display": "system/pantalla", "sound": "system/sonido", "notifications": "system/notificaciones", "powersleep": "system/energia",
            "storagesense": "system/almacenamiento", "multitasking": "system/multitarea", "about": "system/acerca", "clipboard": "system/portapapeles",
            "troubleshoot": "system/problemas", "recovery": "system/recuperacion", "activation": "system/activacion", "nightlight": "system/pantalla/pantalla.noche",
            "bluetooth": "devices", "printers": "devices/impresoras", "mousetouchpad": "devices/raton", "network": "network", "network-status": "network/red.estado",
            "network-ethernet": "network/red.ethernet", "network-wifi": "network/red.wifi", "network-vpn": "network/red.vpn", "network-proxy": "network/red.proxy",
            "personalization": "wallpaper", "personalization-background": "wallpaper/fondo", "colors": "wallpaper/colores", "personalization-colors": "wallpaper/colores",
            "themes": "wallpaper/temas", "fonts": "wallpaper/fuentes", "lockscreen": "wallpaper/bloqueo", "taskbar": "wallpaper/panel.barra", "personalization-start": "wallpaper/panel.inicio",
            "appsfeatures": "apps/apps.instaladas", "defaultapps": "apps/apps.predeterminadas", "startupapps": "apps/apps.inicio",
            "yourinfo": "accounts/cuenta.info", "signinoptions": "accounts/cuenta.acceso", "otherusers": "accounts/cuenta.usuarios",
            "dateandtime": "language/hora.fecha", "regionformatting": "language/hora.region", "regionlanguage": "language/hora.region", "typing": "language/hora.teclado",
            "gaming-gamemode": "gaming/juego.modo", "gaming-gamedvr": "gaming/juego.capturas", "easeofaccess": "accessibility", "windowsupdate": "updates",
            "windowsdefender": "privacy/seg.linux", "privacy-webcam": "privacy/seg.camara", "privacy-microphone": "privacy/seg.micro"
        })

    function terminal(): void {
        Quickshell.execDetached([...GlobalConfig.general.apps.terminal]);
    }

    function open(what: string): void {
        Quickshell.execDetached(["xdg-open", what]);
    }

    function app(ids: var, words: string): void {
        const all = [...DesktopEntries.applications.values];
        const entry = ids.map(id => all.find(a => a.id === id)).find(a => a) ?? Apps.search(words)[0];
        if (entry)
            Apps.launch(entry);
        else
            failed(words);
    }

    function expand(text: string): string {
        const env = {
            temp: "/tmp", tmp: "/tmp", userprofile: home, homepath: home, username: Quickshell.env("USER"), appdata: `${home}/.config`,
            localappdata: `${home}/.local/share`, programdata: "/etc", programfiles: "/usr/share/applications", windir: "/usr", systemroot: "/usr", systemdrive: "/",
            public: "/home", path: Quickshell.env("PATH")
        };
        return text.replace(/%([^%]+)%/g, (all, name) => env[name.toLowerCase()] ?? Quickshell.env(name) ?? all)
            .replace(/\$\{?(\w+)\}?/g, (all, name) => Quickshell.env(name) ?? all)
            .replace(/^~(?=\/|$)/, home)
            .replace(/^shell:(\w+)$/i, (all, name) => ({ startup: `${home}/.config/autostart`, downloads: `${home}/Downloads`, desktop: `${home}/Desktop`, fonts: `${home}/.local/share/fonts`, recyclebinfolder: "trash:///" })[name.toLowerCase()] ?? all);
    }

    function run(typed: string, admin: bool): void {
        const text = typed.trim();
        if (!text)
            return;
        const low = text.toLowerCase().replace(/\.exe$/, "");
        const page = low.match(/^ms-settings:(.*)$/);
        if (page) {
            settings(pages[page[1]] ?? "home");
            return done(text);
        }
        if (!admin && windows[low]) {
            windows[low]();
            return done(text);
        }
        const cmd = expand(text);
        if (/^[a-z][a-z0-9+.-]*:\/\//i.test(cmd) || /^(mailto|tel|steam|magnet):/i.test(cmd)) {
            open(cmd);
            return done(text);
        }
        if (/^www\.[^\s]+$/i.test(cmd)) {
            open(`https://${cmd}`);
            return done(text);
        }
        const word = cmd.split(/\s+/)[0];
        // Una aplicación con ficha propia se abre como desde Inicio
        if (!admin && word === cmd && !cmd.includes("/")) {
            const all = [...DesktopEntries.applications.values];
            const l = cmd.toLowerCase();
            const entry = all.find(a => a.id.toLowerCase() === l || a.name.toLowerCase() === l || a.id.toLowerCase().split(".").pop() === l) ?? all.find(a => !a.runInTerminal && (a.command[0] ?? "").split("/").pop() === cmd && a.command.length <= 2);
            if (entry) {
                Apps.launch(entry);
                return done(text);
            }
        }
        what.typed = text;
        what.cmd = cmd;
        what.admin = admin;
        what.exec([script, "que", cmd]);
    }

    function go(kind: string, text: string, cmd: string, admin: bool): void {
        const term = GlobalConfig.general.apps.terminal;
        const wait = L10n.t("Presiona Intro para cerrar");
        if (kind === "carpeta" || kind === "archivo") {
            open(cmd);
        } else if (kind === "nada") {
            const entry = [...DesktopEntries.applications.values].find(a => a.name.toLowerCase() === cmd.toLowerCase());
            if (!entry)
                return failed(text);
            Apps.launch(entry);
        } else if (admin) {
            Quickshell.execDetached([...term, "-e", script, "consola", `sudo ${cmd}`, wait]);
        } else if (kind === "grafico") {
            Quickshell.execDetached({ command: ["bash", "-c", cmd], workingDirectory: home });
        } else {
            Quickshell.execDetached({ command: [...term, "-e", script, "consola", cmd, wait], workingDirectory: home });
        }
        done(text);
    }

    function done(text: string): void {
        history = [text, ...history.filter(h => h !== text)].slice(0, 26);
        file.setText(JSON.stringify(history));
        launched();
    }

    Process {
        id: what

        property string typed
        property string cmd
        property bool admin

        workingDirectory: root.home
        stdout: StdioCollector {
            onStreamFinished: root.go(text.trim(), what.typed, what.cmd, what.admin)
        }
    }

    FileView {
        id: file

        path: `${Paths.state}/run-history.json`
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                root.history = JSON.parse(text()) ?? [];
            } catch (e) {
                root.history = [];
            }
        }
    }
}
