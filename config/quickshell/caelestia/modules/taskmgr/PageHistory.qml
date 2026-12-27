pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Windows guarda un historial de meses; aquí el kernel solo lleva la cuenta de lo que sigue abierto
Pagina {
    id: root

    required property var win
    readonly property var rows: {
        const t = Procesos.tree;
        const sign = table.descending ? -1 : 1;
        const val = { name: g => g.name.toLowerCase(), time: g => g.t, mem: g => g.m, procs: g => g.pids.length }[table.sortBy];
        return [...t.apps, ...t.back].filter(g => Procesos.matches(g, query)).sort((a, b) => {
            const x = val(a);
            const y = val(b);
            return sign * (typeof x === "number" ? x - y : x.localeCompare(y)) || a.name.localeCompare(b.name);
        }).map(g => ({ key: g.key, icon: g.icon, data: g }));
    }
    readonly property real most: Math.max(1, ...rows.map(r => r.data.t))

    title: L10n.t("Historial de aplicaciones")

    StyledText {
        id: note

        x: 18
        y: 12
        width: parent.width - 36
        text: L10n.t("Uso de recursos de las aplicaciones abiertas, desde que se abrió cada una.")
        color: Fluent.text2
        font: Fluent.font(12)
    }

    Tabla {
        id: table

        anchors.fill: parent
        anchors.topMargin: 38
        focus: true
        rows: root.rows
        sortBy: "time"
        descending: true
        onMenuRequested: (row, item, x, y) => ctx.popup(item, x, y, [
                { text: L10n.t("Ir a detalles"), run: () => root.win.goDetails(row.data.pid) },
                { text: L10n.t("Buscar en línea"), run: () => Acciones.searchOnline(row.data.name) },
                { text: L10n.t("Propiedades"), run: () => root.win.showProperties(row.data.pid) }
            ])
        columns: [
            { id: "name", title: L10n.t("Nombre"), text: r => r.data.name },
            { id: "time", title: L10n.t("Tiempo de CPU"), width: 140, right: true, text: r => Medidor.clock(r.data.t).replace(/^0:/, ""), heat: r => r.data.t / root.most },
            { id: "mem", title: L10n.t("Memoria"), width: 130, right: true, text: r => Medidor.mb(r.data.m) },
            { id: "procs", title: L10n.t("Procesos"), width: 110, right: true, text: r => String(r.data.pids.length) }
        ]
    }

    ContextMenu {
        id: ctx

        onClosed: table.forceActiveFocus()
    }
}
