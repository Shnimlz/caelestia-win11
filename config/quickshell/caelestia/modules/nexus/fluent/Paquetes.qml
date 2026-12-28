pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import qs.services

// Instalar, actualizar y quitar paquetes sin salir de Configuración. El trabajo lo hace `paquetes.sh` por su
// cuenta; aquí solo se lee su registro, así que cerrar la ventana o reiniciar el shell no lo interrumpe.
Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("modules/nexus/paquetes.sh")

    property string kind // repos, aur, todo, quitar, huerfanos, cache, espejos
    property var targets: []
    property bool running
    property bool finished // hay un resultado que enseñar
    property bool ok
    property string error

    property string stage // descargar, comprobar, instalar, retoques, compilar, espera
    property string detail
    property real progress // 0 a 1; negativo: sin saber cuánto falta
    property string speed
    property string eta
    property string size
    property var done: ({}) // paquete → true
    property string current
    property int total
    property list<string> lines
    property list<string> errors
    property bool denied
    property list<string> unbuilt // del AUR, los que no compilaron; todo lo demás sí se instaló
    property bool incomplete // porque su autor enlaza código que no ha publicado

    readonly property bool active: running || finished
    readonly property string title: {
        if (running)
            return ({ instalar: L10n.t("Instalando"), quitar: L10n.t("Desinstalando"), huerfanos: L10n.t("Quitando paquetes huérfanos"), cache: L10n.t("Limpiando paquetes descargados"), espejos: L10n.t("Midiendo servidores") })[kind] ?? L10n.t("Instalando actualizaciones");
        if (denied)
            return L10n.t("No se instaló nada");
        if (unbuilt.length > 0)
            return unbuilt.length === 1 ? L10n.t("1 paquete no se pudo compilar") : L10n.t("%1 paquetes no se pudieron compilar").arg(unbuilt.length);
        if (!ok)
            return L10n.t("No se pudo terminar");
        return ({ instalar: L10n.t("Instalado"), quitar: L10n.t("Desinstalado"), huerfanos: L10n.t("Paquetes huérfanos quitados"), cache: L10n.t("Limpieza terminada"), espejos: L10n.t("Servidores ordenados") })[kind] ?? L10n.t("Actualizaciones instaladas");
    }

    signal ended(kind: string, ok: bool)

    function start(kind: string, targets = []): void {
        if (running)
            return;
        reset();
        root.kind = kind;
        root.targets = targets;
        running = true;
        stage = "espera";
        detail = L10n.t("Esperando tu contraseña…");
        launcher.command = [script, "lanzar", kind, ...targets];
        launcher.running = true;
    }

    function dismiss(): void {
        if (!running)
            reset();
    }

    function reset(): void {
        finished = ok = denied = incomplete = false;
        error = stage = detail = speed = eta = size = current = "";
        progress = -1;
        total = 0;
        done = {};
        lines = [];
        errors = [];
        unbuilt = [];
    }

    function follow(path: string): void {
        tail.running = false;
        tail.command = ["tail", "-c", "+1", "-F", path];
        tail.running = true;
    }

    function clean(text: string): string {
        return text.replace(/\x1b\[[0-9;?]*[a-zA-Z]/g, "").replace(/\x1b[()][AB0]/g, "");
    }

    // Una línea de pacman, paru o makepkg
    function parse(raw: string): void {
        const line = clean(raw).replace(/\s+$/, "");
        if (!line || /^Script (started|done) on /.test(line))
            return;
        let m;

        if ((m = line.match(/^@@INICIO (\S+)\s*(.*)@@$/))) {
            reset();
            kind = m[1];
            targets = m[2] ? m[2].split(" ") : [];
            running = true;
            stage = "espera";
            detail = L10n.t("Esperando tu contraseña…");
            return;
        }
        if ((m = line.match(/^@@FIN (\d+)@@$/))) {
            finish(Number(m[1]));
            return;
        }
        if (line === "@@AUR@@") {
            stage = "compilar";
            detail = L10n.t("Buscando cambios en el AUR…");
            progress = -1;
            return;
        }

        // Progreso total de la descarga: «Total ( 6/41)  506.8 MiB  70.5 MiB/s 00:06 [---] 52%»
        if ((m = line.match(/^\s*Total \(\s*(\d+)\/(\d+)\)\s+([\d.]+ \S+)\s+([\d.]+ \S+)\s+(\S+) \[.*\]\s+(\d+)%/))) {
            download(Number(m[1]), Number(m[2]), m[3], m[4], m[5], Number(m[6]));
            return;
        }
        // Una sola descarga, sin línea de total
        if ((m = line.match(/^\s*(\S+)\s+([\d.]+ [KMG]?i?B)\s+([\d.]+ \S+\/s)\s+(\S+) \[.*\]\s+(\d+)%/))) {
            if (total <= 1)
                download(0, 1, m[2], m[3], m[4], Number(m[5]));
            return;
        }
        // «(12/41) upgrading linux-cachyos   [####] 100%»
        if ((m = line.match(/^\(\s*(\d+)\/(\d+)\) (\w+) (.+?)(?:\s+\[.*\]\s+(\d+)%)?$/))) {
            const i = Number(m[1]);
            const n = Number(m[2]);
            const pct = m[5] === undefined ? 100 : Number(m[5]);
            const verb = ({ upgrading: L10n.t("Actualizando"), installing: L10n.t("Instalando"), reinstalling: L10n.t("Reinstalando"), downgrading: L10n.t("Volviendo atrás"), removing: L10n.t("Quitando") })[m[3]];
            if (verb) {
                stage = "instalar";
                current = m[4].trim();
                detail = L10n.t("%1 %2 (%3 de %4)").arg(verb).arg(current).arg(i).arg(n);
                progress = span(0.55, 0.92, (i - 1 + pct / 100) / n);
                if (pct === 100)
                    mark(current);
            } else if (m[5] !== undefined) {
                stage = "comprobar";
                detail = L10n.t("Comprobando los paquetes…");
                progress = span(0.5, 0.55, (i - 1 + pct / 100) / n);
            } else {
                stage = "retoques";
                current = "";
                detail = L10n.t("Últimos retoques (%1 de %2)").arg(i).arg(n);
                progress = span(0.92, 1, i / n);
            }
            speed = eta = "";
            if (pct === 100)
                push(line.replace(/\s+\[.*$/, ""));
            return;
        }
        if ((m = line.match(/^(?:Packages|Package) \((\d+)\)/)))
            total = Number(m[1]);
        else if ((m = line.match(/^Total Download Size:\s+(.+)$/)))
            size = m[1];
        else if (/^:: Synchronizing/.test(line)) {
            stage = "descargar";
            detail = L10n.t("Consultando los repositorios…");
            progress = -1;
        } else if ((m = line.match(/^==> Making package: (\S+)/))) {
            stage = "compilar";
            current = m[1];
            detail = L10n.t("Compilando %1; puede tardar varios minutos").arg(m[1]);
            progress = -1;
        } else if (/not authorized|dismissed|Error executing command as another user/i.test(line)) {
            denied = true;
        } else if (/not our ref|Direct fetching of that commit failed/.test(line)) {
            incomplete = true;
        } else if ((m = line.match(/^error: packages failed to build: (.+)$/))) {
            // shortcut: solo entiende a paru; con yay sale el error de siempre, hasta que alguien lo use.
            // Cada uno llega como «base-versión-revisión» y, si la base trae otros paquetes, «(uno dos)»
            unbuilt = m[1].split("  ").map(p => p.match(/\((.+)\)$/)?.[1] ?? p.replace(/-[^-]+-[^-]+$/, "")).join(" ").split(" ");
        }
        if ((m = line.match(/^(?:==> ERROR|error): (.+)$/)))
            errors = [...errors, m[1]].slice(-6);
        if (!/\[[-#cCo \u00b7]*\]\s+\d+%$/.test(line))
            push(line);
    }

    function download(i: int, n: int, got: string, rate: string, left: string, pct: int): void {
        stage = "descargar";
        total = n;
        size = got;
        speed = rate;
        eta = /^\d/.test(left) ? left : "";
        detail = n > 1 ? L10n.t("Descargando %1 paquetes").arg(n) : L10n.t("Descargando");
        progress = span(0, 0.5, pct / 100);
    }

    function span(a: real, b: real, t: real): real {
        return a + (b - a) * Math.max(0, Math.min(1, t));
    }

    function mark(name: string): void {
        if (!done[name])
            done = Object.assign({}, done, { [name]: true });
    }

    function push(line: string): void {
        lines = [...lines, line].slice(-200);
    }

    function finish(code: int): void {
        tail.running = false;
        running = false;
        finished = true;
        ok = code === 0;
        progress = ok ? 1 : -1;
        current = speed = eta = "";
        denied = denied && !ok;
        if (ok)
            detail = ({ cache: L10n.t("Se conservan las 2 últimas versiones de cada paquete."), espejos: L10n.t("Las próximas descargas usarán los más rápidos.") })[kind] ?? "";
        else if (denied)
            detail = L10n.t("No escribiste la contraseña, así que no se ha tocado nada.");
        else if (unbuilt.length > 0)
            detail = [`${unbuilt.join(", ")}.`, incomplete && unbuilt.length === 1 ? L10n.t("Su autor publicó una versión a la que le falta código; no es un fallo de tu equipo.") : "", Object.keys(done).length > 0 ? L10n.t("Lo demás está instalado.") : ""].filter(t => t).join(" ");
        else if (errors.some(e => /lock database/.test(e)))
            detail = L10n.t("Otro programa está usando pacman. Espera a que termine y vuelve a intentarlo.");
        else
            detail = errors.length > 0 ? errors.join("\n") : L10n.t("Terminó con el código %1. Mira los detalles.").arg(code);
        ended(kind, ok);
        if (ok)
            Toaster.toast(title, detail, "check_circle", Toast.Success);
        else if (!denied)
            Toaster.toast(title, detail.split("\n")[0], "error", unbuilt.length > 0 ? Toast.Warning : Toast.Error);
    }

    Process {
        id: launcher

        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                if (out.startsWith("/")) {
                    root.follow(out);
                } else {
                    root.errors = [L10n.t("Ya hay otra operación en marcha")];
                    root.finish(3);
                }
            }
        }
    }

    // Si el shell se reinició con una instalación a medias, vuelve a engancharse
    Process {
        running: true
        command: [root.script, "estado"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() && !root.running)
                    root.follow(text.trim());
            }
        }
    }

    Process {
        id: tail

        property string rest

        onRunningChanged: rest = ""
        stdout: SplitParser {
            splitMarker: ""
            onRead: chunk => {
                const parts = (tail.rest + chunk).split(/[\r\n]+/);
                tail.rest = parts.pop();
                for (const p of parts)
                    root.parse(p);
            }
        }
    }
}
