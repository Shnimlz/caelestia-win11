pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.modules.nexus.fluent

// Convierte la lista plana del medidor en lo que enseña «Procesos»: aplicaciones con sus ventanas y
// subprocesos, segundo plano y sistema
Singleton {
    id: root

    property var looks: ({}) // nombre o clase -> { name, icon }

    readonly property var tree: {
        const s = Medidor.sample;
        if (!s)
            return { apps: [], back: [], sys: [] };
        const all = new Map();
        for (const p of s.procs) {
            const f = Medidor.fixed[p.p];
            if (f)
                all.set(p.p, { p: p, f: f, kids: [] });
        }

        // Ventanas de cada proceso
        const wins = new Map();
        for (const t of Hypr.toplevels.values) {
            const ipc = t?.lastIpcObject;
            if (!ipc?.pid || !all.has(ipc.pid))
                continue;
            if (!wins.has(ipc.pid))
                wins.set(ipc.pid, []);
            wins.get(ipc.pid).push(t);
        }

        const owner = new Map(); // pid -> raíz a la que pertenece
        const rootOf = pid => {
            if (owner.has(pid))
                return owner.get(pid);
            const n = all.get(pid);
            const parent = all.get(n.p.pp);
            let r = pid;
            if (!wins.has(pid) && parent && pid !== 1 && n.p.pp !== 1) {
                const up = rootOf(n.p.pp);
                // Cuelga de una app, o es un subproceso del mismo programa
                if (wins.has(up) || (parent.f.n === n.f.n && parent.f.uid === n.f.uid))
                    r = up;
            }
            // El compositor y el gestor de sesión lanzan de todo: lo suyo no es una sola aplicación
            if (r !== pid && /^(Hyprland|systemd|qs|quickshell|\.?quickshell.*)$/.test(all.get(r).f.n) && n.f.n !== all.get(r).f.n)
                r = pid;
            owner.set(pid, r);
            return r;
        };
        for (const pid of all.keys())
            rootOf(pid);
        for (const [pid, r] of owner)
            if (r !== pid)
                all.get(r)?.kids.push(all.get(pid));

        const out = { apps: [], back: [], sys: [] };
        const kernel = [];
        for (const [pid, r] of owner) {
            if (r !== pid)
                continue;
            const n = all.get(pid);
            if (n.f.k) {
                kernel.push(n);
                continue;
            }
            const w = wins.get(pid) ?? [];
            const g = group(n, w);
            (w.length ? out.apps : n.f.uid === Medidor.me ? out.back : out.sys).push(g);
        }
        if (kernel.length) {
            const g = sum(kernel);
            g.key = "kernel";
            g.name = L10n.t("Subprocesos del kernel");
            g.glyph = "memory";
            g.pid = 2;
            g.pids = [];
            g.members = kernel.map(member);
            g.kernel = true;
            out.sys.push(g);
        }
        return out;
    }

    function sum(nodes: var): var {
        const g = { c: 0, m: 0, d: 0, r: 0, g: 0, gm: "", gv: 0, h: 0, t: 0 };
        let top = 0;
        for (const n of nodes) {
            for (const k of ["c", "m", "d", "r", "g", "gv", "h", "t"])
                g[k] += n.p[k];
            if (n.p.g > top) {
                top = n.p.g;
                g.gm = n.p.gm;
            }
        }
        return g;
    }

    function group(n: var, windows: var): var {
        const nodes = [n, ...n.kids];
        const g = sum(nodes);
        const look = lookOf(n, windows[0]?.lastIpcObject?.class ?? "");
        g.key = `g${n.p.p}`;
        g.pid = n.p.p;
        g.pids = nodes.map(x => x.p.p);
        g.name = look.name;
        g.icon = look.icon;
        g.proc = n.f.n;
        g.f = n.f;
        g.state = n.p.s;
        g.idle = nodes.every(x => x.p.ni >= 15) || !!n.p.idle;
        g.windows = windows.map(t => ({ title: t.title, toplevel: t }));
        g.members = nodes.length > 1 ? nodes.map(member) : [];
        return g;
    }

    function member(n: var): var {
        const look = lookOf(n, "");
        return Object.assign({ key: `p${n.p.p}`, pid: n.p.p, pids: [n.p.p], name: n.f.k ? n.f.n : look.name, icon: look.icon, proc: n.f.n, f: n.f, state: n.p.s, windows: [], members: [] },
            { idle: n.p.idle || n.p.ni >= 15, c: n.p.c, m: n.p.m, d: n.p.d, r: n.p.r, g: n.p.g, gm: n.p.gm, gv: n.p.gv, h: n.p.h, t: n.p.t });
    }

    // Nombre bonito e icono: por la clase de la ventana, por el ejecutable o tal cual
    function lookOf(n: var, cls: string): var {
        const key = cls || n.f.n;
        const known = looks[key];
        if (known)
            return known;
        let entry = null;
        if (cls === "org.quickshell" || (!cls && /^(qs|\.?quickshell.*)$/.test(n.f.n))) {
            return looks[key] = { name: "Caelestia", icon: Quickshell.iconPath("preferences-desktop", "application-x-executable") };
        }
        if (!n.f.k && (n.f.uid === Medidor.me || cls))
            entry = DesktopEntries.heuristicLookup(key) ?? null;
        const generic = Quickshell.iconPath("application-x-executable", true) || "";
        return looks[key] = {
            name: entry?.name || cls || n.f.n,
            icon: entry?.icon ? Quickshell.iconPath(entry.icon, "application-x-executable") : generic
        };
    }

    function engine(id: string): string {
        const names = { gfx: "3D", compute: L10n.t("Cómputo"), dec: L10n.t("Descodificar vídeo"), enc: L10n.t("Codificar vídeo"), enc_1: L10n.t("Codificar vídeo"), jpeg: "JPEG", dma: L10n.t("Copiar"), render: "3D", copy: L10n.t("Copiar"), video: L10n.t("Vídeo") };
        return names[id] ?? id;
    }

    // Filtro de la barra de búsqueda: nombre, ejecutable, orden o PID
    function matches(g: var, q: string): bool {
        if (!q)
            return true;
        const t = q.toLowerCase();
        const has = x => (x.name ?? "").toLowerCase().includes(t) || (x.proc ?? "").toLowerCase().includes(t) || (x.f?.cmd ?? "").toLowerCase().includes(t) || String(x.pid) === t;
        return has(g) || g.members.some(has) || g.windows.some(w => w.title.toLowerCase().includes(t));
    }
}
