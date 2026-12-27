pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

// Datos vivos del administrador de tareas. El medidor solo corre mientras hay una ventana abierta.
Singleton {
    id: root

    property int users // ventanas abiertas
    readonly property var speeds: ({ alta: 500, normal: 1000, baja: 4000, pausa: 0 })
    property string speed: "normal"
    readonly property int points: 60

    property var info: null
    property var sample: null
    property int tick
    property var fixed: ({}) // pid -> { n, u, uid, exe, cmd, k }
    readonly property bool ready: sample !== null

    // Historia para las gráficas
    property var cpu: []
    property var kernel: []
    property var cores: []
    property var mem: []
    property var disks: ({}) // id -> { act, lee, esc }
    property var nets: ({}) // nombre -> { baja, sube }
    property var gpus: ({}) // id -> { uso, vram, motores: { gfx: [...] } }

    readonly property int me: Number(uid.text().match(/^Uid:\s+(\d+)/m)?.[1] ?? 1000)

    function push(list: var, v: real): var {
        const out = (list ?? []).slice(-(points - 1));
        out.push(v);
        return out;
    }

    function refresh(): void {
        proc.write("ya\n");
    }

    function take(line: string): void {
        let s;
        try {
            s = JSON.parse(line);
        } catch (e) {
            return console.warn("Administrador de tareas: muestra ilegible");
        }
        if (s.ficha) {
            info = s.ficha;
            return;
        }
        const f = Object.assign({}, fixed, s.nuevos);
        if (tick % 30 === 0) { // olvidar los que ya no existen
            const alive = new Set(s.procs.map(p => String(p.p)));
            for (const pid in f)
                if (!alive.has(pid))
                    delete f[pid];
        }
        fixed = f;
        cpu = push(cpu, s.cpu.uso);
        kernel = push(kernel, s.cpu.kernel);
        cores = s.cpu.nucleos.map((v, i) => push(cores[i], v));
        mem = push(mem, 100 * s.mem.uso / s.mem.total);
        const d = {};
        for (const id in s.discos)
            d[id] = { act: push(disks[id]?.act, s.discos[id].act), lee: push(disks[id]?.lee, s.discos[id].lee), esc: push(disks[id]?.esc, s.discos[id].esc) };
        disks = d;
        const n = {};
        for (const id in s.red)
            n[id] = { baja: push(nets[id]?.baja, s.red[id].baja), sube: push(nets[id]?.sube, s.red[id].sube) };
        nets = n;
        const g = {};
        for (const id in s.gpus) {
            const m = {};
            for (const k of new Set([...Object.keys(gpus[id]?.motores ?? {}), ...Object.keys(s.gpus[id].motores)]))
                m[k] = push(gpus[id]?.motores[k], s.gpus[id].motores[k] ?? 0);
            g[id] = { uso: push(gpus[id]?.uso, s.gpus[id].uso), vram: push(gpus[id]?.vram, s.gpus[id].vram), gtt: push(gpus[id]?.gtt, s.gpus[id].gtt), motores: m };
        }
        gpus = g;
        sample = s;
        tick++;
    }

    // --- Formatos ---------------------------------------------------------------------------------
    function bytes(b: real, decimals = 1): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < 4) {
            b /= 1024;
            i++;
        }
        return `${L10n.num(b, i < 2 || b >= 100 ? 0 : decimals)} ${units[i]}`;
    }

    function mb(b: real): string {
        return `${L10n.num(b / 1048576, 1)} MB`;
    }

    function bits(b: real): string {
        if (b >= 1e9)
            return `${L10n.num(b / 1e9, 1)} Gbps`;
        if (b >= 1e6)
            return `${L10n.num(b / 1e6, 1)} Mbps`;
        return `${L10n.num(b / 1e3, 0)} Kbps`;
    }

    function clock(seconds: real): string {
        const s = Math.floor(seconds);
        const p = n => String(n).padStart(2, "0");
        return `${Math.floor(s / 86400)}:${p(Math.floor(s / 3600) % 24)}:${p(Math.floor(s / 60) % 60)}:${p(s % 60)}`;
    }

    function pct(v: real, decimals = 1): string {
        return `${v === 0 ? "0" : L10n.num(v, decimals)}%`;
    }

    onUsersChanged: {
        if (users === 0) {
            sample = null;
            cpu = kernel = cores = mem = [];
            disks = nets = gpus = fixed = {};
        }
    }
    onSpeedChanged: {
        if (proc.running)
            proc.write(`intervalo ${speeds[speed]}\n`);
    }

    FileView {
        id: uid

        path: "/proc/self/status"
        blockLoading: true
    }

    Process {
        id: proc

        running: root.users > 0
        stdinEnabled: true
        command: ["python3", "-I", Quickshell.shellPath("modules/taskmgr/medidor.py"), String(root.speeds[root.speed])]
        stdout: SplitParser {
            onRead: line => root.take(line)
        }
        stderr: SplitParser {
            onRead: line => console.warn("medidor.py:", line)
        }
    }
}
