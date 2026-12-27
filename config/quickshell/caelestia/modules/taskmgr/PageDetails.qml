pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Pagina {
    id: root

    required property var win
    readonly property var target: table.selectedRow?.data ?? null

    readonly property var priorities: [
        { n: -20, t: L10n.t("Tiempo real") }, { n: -10, t: L10n.t("Alta") }, { n: -5, t: L10n.t("Por encima de lo normal") },
        { n: 0, t: L10n.t("Normal") }, { n: 10, t: L10n.t("Por debajo de lo normal") }, { n: 19, t: L10n.t("Baja") }
    ]

    readonly property var rows: {
        const s = Medidor.sample;
        if (!s)
            return [];
        const q = query.toLowerCase();
        const key = table.sortBy;
        const sign = table.descending ? -1 : 1;
        const list = s.procs.map(p => ({ p: p, f: Medidor.fixed[p.p] })).filter(x => x.f && (!q || x.f.n.toLowerCase().includes(q) || x.f.cmd.toLowerCase().includes(q) || x.f.u.includes(q) || String(x.p.p) === q));
        const val = { name: x => x.f.n.toLowerCase(), pid: x => x.p.p, status: x => status(x), user: x => x.f.u, cpu: x => x.p.c, mem: x => x.p.m, threads: x => x.p.h, nice: x => x.p.ni, time: x => x.p.t, arch: () => 0, desc: x => x.f.cmd }[key];
        return list.sort((a, b) => {
            const x = val(a);
            const y = val(b);
            return sign * (typeof x === "number" ? x - y : x.localeCompare(y)) || a.p.p - b.p.p;
        }).map(x => ({ key: x.p.p, icon: x.f.k ? "" : Procesos.lookOf(x, "").icon, glyph: x.f.k ? "memory" : "", data: x }));
    }

    function status(x: var): string {
        return ({ R: L10n.t("En ejecución"), S: L10n.t("En ejecución"), I: L10n.t("Inactivo"), D: L10n.t("Esperando el disco"), T: L10n.t("Suspendido"), t: L10n.t("En depuración"), Z: L10n.t("Zombi") })[x.p.s] ?? x.p.s;
    }

    function descendants(pid: int): var {
        const out = [pid];
        for (let i = 0; i < out.length; i++)
            for (const p of Medidor.sample.procs)
                if (p.pp === out[i])
                    out.push(p.p);
        return out;
    }

    function ask(pids: var, tree: bool): void {
        stop.pids = pids;
        stop.tree = tree;
        stop.open = true;
    }

    function show(pid: int): void {
        table.reveal(pid);
    }

    function menu(row: var, item: Item, x: real, y: real): void {
        const d = row.data;
        const mine = d.f.uid === Medidor.me;
        ctx.popup(item, x, y, [
            { text: L10n.t("Finalizar tarea"), hint: L10n.t("Supr"), enabled: !d.f.k, run: () => root.ask([d.p.p], false) },
            { text: L10n.t("Finalizar árbol de procesos"), enabled: !d.f.k, run: () => root.ask(root.descendants(d.p.p), true) },
            { separator: true },
            { text: L10n.t("Establecer prioridad"), enabled: !d.f.k, sub: root.priorities.map(p => ({
                            text: p.t,
                            radio: true,
                            checked: p === root.priorities.reduce((a, b) => Math.abs(b.n - d.p.ni) < Math.abs(a.n - d.p.ni) ? b : a),
                            run: () => Acciones.priority(d.p.p, p.n)
                        })) },
            { text: L10n.t("Establecer afinidad"), enabled: !d.f.k, run: () => affinity.show(d) },
            { separator: true },
            { text: L10n.t("Modo de eficiencia"), checked: d.p.idle, enabled: mine, run: () => Acciones.efficiency([d.p.p], !d.p.idle) },
            { text: L10n.t("Crear archivo de volcado de memoria"), enabled: mine, run: () => Acciones.dump(d.p.p) },
            { separator: true },
            { text: L10n.t("Abrir la ubicación del archivo"), enabled: !!d.f.exe, run: () => Acciones.openLocation(d.f.exe) },
            { text: L10n.t("Buscar en línea"), run: () => Acciones.searchOnline(d.f.n) },
            { text: L10n.t("Propiedades"), enabled: !d.f.k, run: () => win.showProperties(d.p.p) },
            { text: L10n.t("Ir a los servicios"), run: () => win.goService(d.p.p) }
        ]);
    }

    title: L10n.t("Detalles")
    tools: [
        Tool {
            icon: "add_task"
            text: L10n.t("Ejecutar nueva tarea")
            onClicked: root.win.newTask()
        },
        Tool {
            icon: "block"
            text: L10n.t("Finalizar tarea")
            disabled: !root.target || root.target.f.k
            onClicked: root.ask([root.target.p.p], false)
        }
    ]

    Keys.onDeletePressed: {
        if (target && !target.f.k)
            ask([target.p.p], false);
    }

    Tabla {
        id: table

        anchors.fill: parent
        focus: true
        rowHeight: 28
        firstWidth: 220
        rows: root.rows
        hidden: root.win.prefs.hiddenDetails ?? ({ threads: true, nice: true, time: true })
        widths: root.win.prefs.widthsDetails ?? ({})
        empty: Medidor.ready ? L10n.t("No hay procesos que coincidan con la búsqueda") : L10n.t("Leyendo los procesos…")
        onLayoutChanged: root.win.setPref("widthsDetails", widths)
        onMenuRequested: (row, item, x, y) => root.menu(row, item, x, y)
        onHeaderMenu: (item, x, y) => ctx.popup(item, x, y, columns.slice(1).map(c => ({
                        text: c.title,
                        checked: !hidden[c.id],
                        run: () => {
                            const h = Object.assign({}, hidden);
                            h[c.id] = !h[c.id];
                            root.win.setPref("hiddenDetails", h);
                        }
                    })))

        columns: [
            { id: "name", title: L10n.t("Nombre"), text: r => r.data.f.n },
            { id: "pid", title: "PID", width: 76, right: true, text: r => String(r.data.p.p) },
            { id: "status", title: L10n.t("Estado"), width: 130, text: r => root.status(r.data) },
            { id: "user", title: L10n.t("Nombre de usuario"), width: 130, text: r => r.data.f.u },
            { id: "cpu", title: "CPU", width: 60, right: true, text: r => String(Math.round(r.data.p.c)).padStart(2, "0") },
            { id: "mem", title: L10n.t("Memoria (espacio privado)"), width: 160, right: true, text: r => `${L10n.num(r.data.p.m / 1024, 0)} K` },
            { id: "threads", title: L10n.t("Subprocesos"), width: 90, right: true, text: r => String(r.data.p.h) },
            { id: "nice", title: L10n.t("Prioridad"), width: 80, right: true, text: r => String(r.data.p.ni) },
            { id: "time", title: L10n.t("Tiempo de CPU"), width: 110, right: true, text: r => Medidor.clock(r.data.p.t).replace(/^0:/, "") },
            { id: "desc", title: L10n.t("Línea de comandos"), width: 320, dim: true, text: r => r.data.f.cmd || (r.data.f.k ? L10n.t("Subproceso del kernel") : "") }
        ]
    }

    ContextMenu {
        id: ctx

        onClosed: table.forceActiveFocus()
    }

    ContentDialog {
        id: stop

        property var pids: []
        property bool tree
        readonly property string name: Medidor.fixed[pids[0]]?.n ?? ""

        title: tree ? L10n.t("¿Quieres finalizar el árbol de procesos de %1?").arg(name) : L10n.t("¿Quieres finalizar %1?").arg(name)
        message: Acciones.isCritical(name, pids[0] ?? 0) ? L10n.t("Si lo finalizas, tu sesión se puede cerrar o quedar inutilizable, y perderás el trabajo sin guardar.") : L10n.t("Si hay algún programa abierto asociado a este proceso, se cerrará y perderás los datos no guardados.")
        acceptLabel: tree ? L10n.t("Finalizar árbol de procesos") : L10n.t("Finalizar proceso")
        accentCancel: true
        onAccepted: Acciones.end(pids)
    }

    ContentDialog {
        id: affinity

        property var target: null
        property var on: []

        function show(d: var): void {
            target = d;
            cpus.args = [String(d.p.p)];
            cpus.reload();
        }

        title: L10n.t("Afinidad del procesador")
        message: L10n.t("¿Qué procesadores pueden ejecutar «%1»?").arg(target?.f.n ?? "")
        acceptAllowed: on.some(x => x)
        onAccepted: Acciones.affinity(target.p.p, on.map((x, i) => x ? i : -1).filter(i => i >= 0).join(","))
        content: Column {
            Casilla {
                readonly property bool all: affinity.on.every(x => x)

                text: L10n.t("<Todos los procesadores>")
                checked: all
                onToggled: affinity.on = affinity.on.map(() => !all)
            }
            Grid {
                columns: 4

                Repeater {
                    model: affinity.on.length

                    Casilla {
                        required property int index

                        width: 98
                        text: `CPU ${index}`
                        checked: !!affinity.on[index]
                        onToggled: affinity.on = affinity.on.map((x, i) => i === index ? !x : x)
                    }
                }
            }
        }
    }

    Datos {
        id: cpus

        auto: false
        script: "modules/taskmgr/datos.sh"
        cmd: "propiedades"
        onLoaded: {
            const n = Medidor.info?.cpu.logicos ?? 1;
            const set = new Set();
            for (const part of (value?.cpus || `0-${n - 1}`).split(",")) {
                const [a, b] = part.split("-").map(Number);
                for (let i = a; i <= (b ?? a); i++)
                    set.add(i);
            }
            affinity.on = Array.from({ length: n }, (_, i) => set.has(i));
            affinity.open = true;
        }
    }
}
