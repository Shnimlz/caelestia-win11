pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import qs.services

// Órdenes sobre procesos y servicios. Lo que no es tuyo pasa por polkit, que pide la contraseña.
Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("modules/taskmgr/acciones.sh")
    // Sin estos se cae la sesión: antes de terminarlos se pregunta, como hace Windows con los suyos
    readonly property var critical: ["Hyprland", "qs", "quickshell", "systemd", "dbus-broker", "dbus-broker-launch", "dbus-daemon", "systemd-logind", "greetd", "sddm", "Xwayland", "polkitd"]

    signal changed

    function isCritical(name: string, pid: int): bool {
        return pid === 1 || critical.includes(name);
    }

    function owned(pids: var): var {
        return pids.filter(p => Medidor.fixed[p]?.uid === Medidor.me);
    }

    function end(pids: var): void {
        const mine = owned(pids);
        const others = pids.filter(p => !mine.includes(p));
        if (mine.length)
            Quickshell.execDetached([script, "terminar", ...mine.map(String)]);
        if (others.length)
            Quickshell.execDetached(["pkexec", script, "terminar", ...others.map(String)]);
        soon.restart();
    }

    function efficiency(pids: var, on: bool): void {
        const mine = owned(pids);
        if (mine.length)
            Quickshell.execDetached([script, "eficiencia", on ? "si" : "no", ...mine.map(String)]);
        soon.restart();
    }

    function priority(pid: int, nice: int): void {
        Quickshell.execDetached([script, "prioridad", String(nice), String(pid)]);
    }

    function affinity(pid: int, cores: string): void {
        Quickshell.execDetached([script, "afinidad", cores, String(pid)]);
    }

    function dump(pid: int): void {
        dumper.exec([script, "volcado", String(pid), `${Quickshell.env("HOME")}/Volcados`]);
    }

    function openLocation(exe: string): void {
        if (exe)
            Quickshell.execDetached(["xdg-open", exe.replace(/\/[^/]*$/, "")]);
    }

    function searchOnline(name: string): void {
        Quickshell.execDetached(["xdg-open", `https://www.google.com/search?q=${encodeURIComponent(name + " linux")}`]);
    }

    function startup(entry: var, on: bool): void {
        Quickshell.execDetached([script, "arranque", entry.file, entry.id, on ? "on" : "off"]);
        soon.restart();
    }

    function service(name: string, user: bool, action: string): void {
        Quickshell.execDetached(["systemctl", ...(user ? ["--user"] : []), action, name]);
        later.restart();
    }

    Timer {
        id: soon

        interval: 350
        onTriggered: {
            Medidor.refresh();
            root.changed();
        }
    }

    Timer {
        id: later

        interval: 1200
        onTriggered: root.changed()
    }

    Process {
        id: dumper

        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim();
                if (f)
                    Toaster.toast(L10n.t("Volcado de memoria creado"), f, "save");
                else
                    Toaster.toast(L10n.t("No se pudo crear el volcado"), L10n.t("Hace falta gdb y tu contraseña."), "error");
            }
        }
    }
}
