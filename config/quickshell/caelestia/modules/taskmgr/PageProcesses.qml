pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Pagina {
    id: root

    required property var win
    property var open: ({}) // grupos desplegados
    readonly property var chosen: table.selectedRow
    readonly property var target: chosen?.data ?? null

    function endTask(row: var): void {
        if (!row)
            return;
        if (row.window)
            return row.window.toplevel.wayland?.close();
        const g = row.data;
        if (!g.pids.length)
            return;
        if (g.pids.some(p => Acciones.isCritical(Medidor.fixed[p]?.n ?? "", p))) {
            warn.target = g;
            warn.sure = false;
            warn.open = true;
        } else {
            Acciones.end(g.pids);
        }
    }

    function menu(row: var, item: Item, x: real, y: real): void {
        const g = row.data;
        if (row.window)
            return ctx.popup(item, x, y, [
                { text: L10n.t("Cambiar a"), run: () => win.focusToplevel(row.window.toplevel) },
                { text: L10n.t("Traer al frente"), run: () => win.focusToplevel(row.window.toplevel) },
                { text: L10n.t("Minimizar"), enabled: Hooks.hasFunction("aero.minimize"), run: () => Hooks.call("aero.minimize", [row.window.toplevel]) },
                { separator: true },
                { text: L10n.t("Finalizar tarea"), run: () => root.endTask(row) }
            ]);
        const mine = !g.kernel && g.f?.uid === Medidor.me;
        const valueMenu = (key, a, b) => [
            { text: a, radio: true, checked: win.prefs[key] !== "pct", run: () => win.setPref(key, "abs") },
            { text: b, radio: true, checked: win.prefs[key] === "pct", run: () => win.setPref(key, "pct") }
        ];
        ctx.popup(item, x, y, [
            { text: row.expanded ? L10n.t("Contraer") : L10n.t("Expandir"), enabled: !!row.expandable, run: () => root.toggle(row) },
            { text: L10n.t("Finalizar tarea"), enabled: g.pids.length > 0, run: () => root.endTask(row) },
            { text: L10n.t("Modo de eficiencia"), checked: !!g.idle, enabled: mine, run: () => root.askEfficiency(g) },
            { text: L10n.t("Valores de recursos"), sub: [
                    { text: L10n.t("Memoria"), sub: valueMenu("mem", L10n.t("Valores"), L10n.t("Porcentajes")) },
                    { text: L10n.t("Disco"), sub: valueMenu("disk", L10n.t("Valores"), L10n.t("Porcentajes")) },
                    { text: L10n.t("Red"), sub: valueMenu("net", L10n.t("Valores"), L10n.t("Porcentajes")) }
                ] },
            { text: L10n.t("Crear archivo de volcado de memoria"), enabled: mine, run: () => Acciones.dump(g.pid) },
            { separator: true },
            { text: L10n.t("Ir a detalles"), enabled: !g.kernel, run: () => win.goDetails(g.pid) },
            { text: L10n.t("Abrir la ubicación del archivo"), enabled: !!g.f?.exe, run: () => Acciones.openLocation(g.f.exe) },
            { text: L10n.t("Buscar en línea"), run: () => Acciones.searchOnline(g.proc ?? g.name) },
            { text: L10n.t("Propiedades"), enabled: !g.kernel, run: () => win.showProperties(g.pid) }
        ]);
    }

    function askEfficiency(g: var): void {
        if (!g?.pids.length)
            return;
        if (g.idle || win.prefs.noAskEco)
            return Acciones.efficiency(g.pids, !g.idle);
        eco.target = g;
        eco.open = true;
    }

    function toggle(row: var): void {
        const o = Object.assign({}, open);
        o[row.key] = !o[row.key];
        open = o;
    }

    readonly property var rows: {
        const t = Procesos.tree;
        const key = table.sortBy;
        const sign = table.descending ? -1 : 1;
        const byName = (a, b) => a.name.localeCompare(b.name);
        const field = { cpu: "c", mem: "m", disk: "d", net: "r", gpu: "g", engine: "gm", pid: "pid", proc: "proc", cmd: "cmd" }[key];
        const cmp = (a, b) => {
            if (key === "name")
                return sign * byName(a, b);
            if (key === "status")
                return sign * root.status(a).localeCompare(root.status(b)) || byName(a, b);
            const x = field === "cmd" ? a.f?.cmd ?? "" : a[field] ?? "";
            const y = field === "cmd" ? b.f?.cmd ?? "" : b[field] ?? "";
            return sign * (typeof x === "number" ? x - y : String(x).localeCompare(String(y))) || byName(a, b);
        };
        const out = [];
        const add = list => {
            for (const g of list.filter(g => Procesos.matches(g, root.query)).sort(cmp)) {
                const expandable = g.members.length > 0 || g.windows.length > 0;
                const expanded = !!root.open[g.key];
                out.push({ key: g.key, indent: 0, expandable: expandable, expanded: expanded, icon: g.icon, glyph: g.glyph, data: g });
                if (!expanded)
                    continue;
                g.windows.forEach((w, i) => out.push({ key: `${g.key}w${i}`, indent: 1, icon: g.icon, window: w, data: g }));
                if (g.members.length)
                    for (const m of [...g.members].sort(cmp))
                        out.push({ key: `${g.key}${m.key}`, indent: 1, icon: m.icon, data: m });
            }
        };
        const block = (id, title, list) => {
            const n = list.length;
            if (!n)
                return;
            out.push({ key: `h${id}`, header: true, title: `${title} (${n})` });
            add(list);
        };
        if (win.prefs.group !== false) {
            block("a", L10n.t("Aplicaciones"), t.apps);
            block("b", L10n.t("Procesos en segundo plano"), t.back);
            block("s", L10n.t("Procesos del sistema"), t.sys);
        } else {
            add([...t.apps, ...t.back, ...t.sys]);
        }
        return out;
    }

    function status(g: var): string {
        if (g.state === "T" || g.state === "t")
            return L10n.t("Suspendido");
        if (g.state === "Z")
            return L10n.t("Zombi");
        return g.idle ? L10n.t("Modo de eficiencia") : "";
    }

    title: L10n.t("Procesos")
    tools: [
        Tool {
            icon: "add_task"
            text: L10n.t("Ejecutar nueva tarea")
            onClicked: root.win.newTask()
        },
        Tool {
            icon: "block"
            text: L10n.t("Finalizar tarea")
            disabled: !root.chosen || (!root.chosen.window && !root.target?.pids.length)
            onClicked: root.endTask(root.chosen)
        },
        Tool {
            icon: "eco"
            text: L10n.t("Modo de eficiencia")
            disabled: !root.chosen || !!root.chosen.window || root.target?.f?.uid !== Medidor.me
            onClicked: root.askEfficiency(root.target)
        },
        Tool {
            id: view

            icon: "view_agenda"
            text: L10n.t("Vista")
            onClicked: ctx.popup(view, 0, view.height + 4, [
                { text: L10n.t("Agrupar por tipo"), checked: root.win.prefs.group !== false, run: () => root.win.setPref("group", root.win.prefs.group === false) },
                { separator: true },
                { text: L10n.t("Expandir todo"), run: () => {
                        const o = {};
                        for (const g of [...Procesos.tree.apps, ...Procesos.tree.back, ...Procesos.tree.sys])
                            o[g.key] = true;
                        root.open = o;
                    } },
                { text: L10n.t("Contraer todo"), run: () => root.open = {} }
            ])
        }
    ]

    Keys.onDeletePressed: endTask(chosen)

    Tabla {
        id: table

        readonly property var s: Medidor.sample
        readonly property real linkSpeed: Math.max(0, ...Object.values(s?.red ?? {}).filter(n => n.on && !n.virtual).map(n => n.vel)) * 1e6 || 1e9
        readonly property real diskTop: Math.max(1, ...(s?.procs ?? []).map(p => p.d))

        anchors.fill: parent
        focus: true
        tallHeader: true
        firstWidth: 240
        rows: root.rows
        hidden: root.win.prefs.hiddenColumns ?? ({ pid: true, proc: true, cmd: true, gpuengine: true })
        widths: root.win.prefs.widths ?? ({})
        sortBy: root.win.prefs.sortBy ?? "name"
        descending: root.win.prefs.descending ?? false
        empty: Medidor.ready ? L10n.t("No hay procesos que coincidan con la búsqueda") : L10n.t("Leyendo los procesos…")
        onSorted: (id, desc) => {
            root.win.setPref("sortBy", id);
            root.win.setPref("descending", desc);
        }
        onLayoutChanged: root.win.setPref("widths", widths)
        onToggled: row => root.toggle(row)
        onActivated: row => {
            if (row.window)
                root.win.focusToplevel(row.window.toplevel);
        }
        onMenuRequested: (row, item, x, y) => root.menu(row, item, x, y)
        onHeaderMenu: (item, x, y) => ctx.popup(item, x, y, columns.slice(1).map(c => ({
                        text: c.title,
                        checked: !hidden[c.id],
                        run: () => {
                            const h = Object.assign({}, hidden);
                            h[c.id] = !h[c.id];
                            root.win.setPref("hiddenColumns", h);
                        }
                    })))

        columns: [
            { id: "name", title: L10n.t("Nombre"), text: r => r.window ? r.window.title : r.indent || r.data.pids.length < 2 ? r.data.name : `${r.data.name} (${r.data.pids.length})` },
            { id: "status", title: L10n.t("Estado"), width: 150, dim: true, text: r => r.window ? "" : root.status(r.data), icon: r => r.window ? "" : r.data.idle ? "eco" : r.data.state === "T" ? "pause" : "" },
            { id: "pid", title: "PID", width: 80, right: true, text: r => r.window ? "" : String(r.data.pid) },
            { id: "proc", title: L10n.t("Nombre del proceso"), width: 170, dim: true, text: r => r.window ? "" : r.data.proc ?? "" },
            { id: "cmd", title: L10n.t("Línea de comandos"), width: 280, dim: true, text: r => r.window ? "" : r.data.f?.cmd ?? "" },
            { id: "cpu", title: "CPU", width: 74, right: true, total: () => Medidor.pct(table.s?.cpu.uso ?? 0, 0), text: r => r.window ? "" : Medidor.pct(r.data.c), heat: r => r.window ? 0 : r.data.c / 60 },
            { id: "mem", title: L10n.t("Memoria"), width: 104, right: true, total: () => Medidor.pct(table.s ? 100 * table.s.mem.uso / table.s.mem.total : 0, 0), text: r => r.window ? "" : root.win.prefs.mem === "pct" ? Medidor.pct(100 * r.data.m / table.s?.mem.total) : Medidor.mb(r.data.m), heat: r => r.window ? 0 : r.data.m / table.s?.mem.total * 4 },
            { id: "disk", title: L10n.t("Disco"), width: 86, right: true, total: () => Medidor.pct(Math.max(0, ...Object.values(table.s?.discos ?? {}).map(d => d.act)), 0), text: r => r.window ? "" : root.win.prefs.disk === "pct" ? Medidor.pct(Math.min(100, r.data.d / 5e6)) : `${L10n.num(r.data.d / 1048576, r.data.d > 0 ? 1 : 0)} MB/s`, heat: r => r.window ? 0 : r.data.d / 5e7 },
            { id: "net", title: L10n.t("Red"), width: 86, right: true, total: () => Medidor.pct(100 * Object.values(table.s?.red ?? {}).filter(n => !n.virtual).reduce((a, n) => a + n.baja + n.sube, 0) / table.linkSpeed, 0), text: r => r.window ? "" : !table.s?.redproc ? "—" : root.win.prefs.net === "pct" ? Medidor.pct(100 * r.data.r / table.linkSpeed) : `${L10n.num(r.data.r / 1e6, r.data.r > 0 ? 1 : 0)} Mbps`, heat: r => r.window ? 0 : r.data.r / 5e7 },
            { id: "gpu", title: "GPU", width: 74, right: true, total: () => Medidor.pct(Math.max(0, ...Object.values(table.s?.gpus ?? {}).map(g => g.uso)), 0), text: r => r.window ? "" : Medidor.pct(r.data.g), heat: r => r.window ? 0 : r.data.g / 60 },
            { id: "gpuengine", title: L10n.t("Motor de GPU"), width: 130, dim: true, text: r => r.window || !r.data.gm ? "" : `GPU 0 - ${Procesos.engine(r.data.gm)}` }
        ]
    }

    ContextMenu {
        id: ctx

        onClosed: table.forceActiveFocus()
    }

    ContentDialog {
        id: warn

        property var target: null
        property bool sure

        title: L10n.t("¿Quieres finalizar el proceso del sistema «%1»?").arg(target?.name ?? "")
        message: L10n.t("Si lo finalizas, tu sesión se puede cerrar o quedar inutilizable, y perderás el trabajo sin guardar.")
        acceptLabel: L10n.t("Finalizar")
        acceptAllowed: sure
        accentCancel: true
        onAccepted: Acciones.end(target.pids)
        content: Casilla {
            text: L10n.t("Descartar los datos no guardados y finalizar")
            checked: warn.sure
            onToggled: warn.sure = !warn.sure
        }
    }

    ContentDialog {
        id: eco

        property var target: null

        title: L10n.t("¿Activar el modo de eficiencia para «%1»?").arg(target?.name ?? "")
        message: L10n.t("Baja la prioridad del proceso para que solo use el procesador cuando nadie más lo necesite. En algunas aplicaciones puede causar tirones.")
        acceptLabel: L10n.t("Activar modo de eficiencia")
        onAccepted: Acciones.efficiency(target.pids, true)
        content: Casilla {
            text: L10n.t("No volver a preguntar")
            checked: !!root.win.prefs.noAskEco
            onToggled: root.win.setPref("noAskEco", !root.win.prefs.noAskEco)
        }
    }
}
