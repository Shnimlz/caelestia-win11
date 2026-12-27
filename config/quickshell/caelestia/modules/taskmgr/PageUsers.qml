pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.nexus
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Pagina {
    id: root

    required property var win
    property var open: ({})
    readonly property var logged: (data.value ?? []).filter(s => s[6] === "user").map(s => s[2])
    readonly property var rows: {
        const t = Procesos.tree;
        const users = {};
        for (const g of [...t.apps, ...t.back, ...t.sys]) {
            if (g.kernel)
                continue;
            const u = g.f.u;
            const e = users[u] = users[u] ?? { name: u, list: [], n: 0, c: 0, m: 0, d: 0, r: 0, g: 0 };
            for (const k of ["c", "m", "d", "r", "g"])
                e[k] += g[k];
            e.n += g.pids.length;
            e.list.push(g);
        }
        const key = { cpu: "c", mem: "m", disk: "d", net: "r", gpu: "g" }[table.sortBy];
        const sign = table.descending ? -1 : 1;
        const cmp = (a, b) => (key ? sign * (a[key] - b[key]) : sign * a.name.localeCompare(b.name)) || a.name.localeCompare(b.name);
        // Los de verdad primero; las cuentas de servicio, después
        const all = Object.values(users).filter(u => !query || u.name.includes(query.toLowerCase())).sort((a, b) => Number(logged.includes(b.name)) - Number(logged.includes(a.name)) || cmp(a, b));
        const out = [];
        for (const u of all) {
            const real = logged.includes(u.name);
            const expanded = open[u.name] ?? false;
            out.push({ key: u.name, expandable: true, expanded: expanded, glyph: real ? "account_circle" : "manufacturing", data: u, user: true, real: real });
            if (expanded)
                for (const g of u.list.sort(cmp))
                    out.push({ key: `${u.name}/${g.key}`, indent: 1, icon: g.icon, data: g });
        }
        return out;
    }
    readonly property var target: table.selectedRow

    function signOut(name: string): void {
        out.user = name;
        out.open = true;
    }

    title: L10n.t("Usuarios")
    tools: [
        Tool {
            icon: "logout"
            text: L10n.t("Desconectar")
            disabled: !root.target?.real
            onClicked: root.signOut(root.target.data.name)
        },
        Tool {
            icon: "manage_accounts"
            text: L10n.t("Administrar cuentas de usuario")
            onClicked: WindowFactory.create(null, {}, "accounts/cuenta.usuarios")
        }
    ]

    Datos {
        id: data

        script: "modules/taskmgr/datos.sh"
        cmd: "usuarios"
    }

    Tabla {
        id: table

        readonly property var s: Medidor.sample

        anchors.fill: parent
        focus: true
        tallHeader: true
        rows: root.rows
        onToggled: row => {
            const o = Object.assign({}, root.open);
            o[row.key] = !o[row.key];
            root.open = o;
        }
        onMenuRequested: (row, item, x, y) => ctx.popup(item, x, y, row.user ? [
                { text: row.expanded ? L10n.t("Contraer") : L10n.t("Expandir"), run: () => table.toggled(row) },
                { text: L10n.t("Desconectar"), enabled: row.real, run: () => root.signOut(row.data.name) }
            ] : [
                { text: L10n.t("Finalizar tarea"), run: () => Acciones.end(row.data.pids) },
                { text: L10n.t("Ir a detalles"), run: () => root.win.goDetails(row.data.pid) },
                { text: L10n.t("Propiedades"), run: () => root.win.showProperties(row.data.pid) }
            ])
        columns: [
            { id: "name", title: L10n.t("Usuario"), text: r => r.user ? `${r.data.name} (${r.data.n})` : r.data.name },
            { id: "status", title: L10n.t("Estado"), width: 130, dim: true, text: r => r.real ? L10n.t("Conectado") : r.user ? L10n.t("Cuenta de servicio") : "" },
            { id: "cpu", title: "CPU", width: 90, right: true, total: () => Medidor.pct(table.s?.cpu.uso ?? 0, 0), text: r => Medidor.pct(r.data.c), heat: r => r.data.c / 60 },
            { id: "mem", title: L10n.t("Memoria"), width: 120, right: true, total: () => Medidor.pct(table.s ? 100 * table.s.mem.uso / table.s.mem.total : 0, 0), text: r => Medidor.mb(r.data.m), heat: r => r.data.m / (table.s?.mem.total ?? 1) * 2 },
            { id: "disk", title: L10n.t("Disco"), width: 100, right: true, text: r => `${L10n.num(r.data.d / 1048576, r.data.d > 0 ? 1 : 0)} MB/s`, heat: r => r.data.d / 5e7 },
            { id: "gpu", title: "GPU", width: 90, right: true, text: r => Medidor.pct(r.data.g), heat: r => r.data.g / 60 }
        ]
    }

    ContextMenu {
        id: ctx

        onClosed: table.forceActiveFocus()
    }

    ContentDialog {
        id: out

        property string user

        title: L10n.t("¿Desconectar a %1?").arg(user)
        message: L10n.t("Se cerrará su sesión con todos sus programas, y se perderá lo que no haya guardado.")
        acceptLabel: L10n.t("Desconectar usuario")
        accentCancel: true
        onAccepted: Quickshell.execDetached(["loginctl", "terminate-user", user])
    }
}
