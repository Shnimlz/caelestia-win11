pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Pagina {
    id: root

    required property var win
    property int wantedPid: -1
    readonly property var target: table.selectedRow?.data ?? null
    readonly property var rows: {
        const q = query.toLowerCase();
        const sign = table.descending ? -1 : 1;
        const val = { name: x => x.id.toLowerCase(), pid: x => x.pid, desc: x => x.d.toLowerCase(), status: x => state(x), group: x => x.a, start: x => x.f }[table.sortBy];
        return (data.value ?? []).filter(x => !q || x.id.toLowerCase().includes(q) || x.d.toLowerCase().includes(q) || String(x.pid) === q).sort((a, b) => {
            const x = val(a);
            const y = val(b);
            return sign * (typeof x === "number" ? x - y : x.localeCompare(y)) || a.id.localeCompare(b.id);
        }).map(x => ({ key: `${x.a}/${x.id}`, glyph: "settings_suggest", data: x }));
    }

    function state(x: var): string {
        return ({ active: x.s === "exited" ? L10n.t("Completado") : L10n.t("En ejecución"), inactive: L10n.t("Detenido"), failed: L10n.t("Con error"), activating: L10n.t("Iniciándose"), deactivating: L10n.t("Deteniéndose") })[x.e] ?? x.e;
    }

    function startType(f: string): string {
        return ({ enabled: L10n.t("Automático"), "enabled-runtime": L10n.t("Automático"), disabled: L10n.t("Manual"), static: L10n.t("Bajo demanda"), indirect: L10n.t("Bajo demanda"), generated: L10n.t("Automático"), masked: L10n.t("Deshabilitado"), alias: L10n.t("Alias"), transient: L10n.t("Temporal") })[f] ?? f;
    }

    function act(x: var, action: string): void {
        Acciones.service(`${x.id}.service`, x.a === "usuario", action);
    }

    // Desde «Detalles»: el servicio al que pertenece un proceso
    function find(pid: int): void {
        wantedPid = pid;
        apply();
    }

    function apply(): void {
        if (wantedPid < 0 || !data.value)
            return;
        let pid = wantedPid;
        for (let i = 0; i < 8 && pid > 1; i++) {
            const s = data.value.find(x => x.pid === pid);
            if (s) {
                table.reveal(`${s.a}/${s.id}`);
                break;
            }
            pid = Medidor.sample?.procs.find(p => p.p === pid)?.pp ?? 0;
        }
        wantedPid = -1;
    }

    title: L10n.t("Servicios")
    tools: [
        Tool {
            icon: "play_arrow"
            text: L10n.t("Iniciar")
            disabled: !root.target || root.target.e === "active"
            onClicked: root.act(root.target, "start")
        },
        Tool {
            icon: "stop"
            text: L10n.t("Detener")
            disabled: !root.target || root.target.e !== "active"
            onClicked: root.act(root.target, "stop")
        },
        Tool {
            icon: "restart_alt"
            text: L10n.t("Reiniciar")
            disabled: !root.target || root.target.e !== "active"
            onClicked: root.act(root.target, "restart")
        }
    ]

    Datos {
        id: data

        script: "modules/taskmgr/datos.sh"
        cmd: "servicios"
        onLoaded: root.apply()
    }

    Timer {
        interval: 6000
        repeat: true
        running: root.visible && Medidor.speed !== "pausa"
        onTriggered: data.reload()
    }

    Connections {
        function onChanged(): void {
            data.reload();
        }

        target: Acciones
    }

    Tabla {
        id: table

        anchors.fill: parent
        focus: true
        rowHeight: 28
        firstWidth: 250
        rows: root.rows
        widths: root.win.prefs.widthsServices ?? ({})
        empty: data.value ? L10n.t("No hay servicios que coincidan con la búsqueda") : L10n.t("Leyendo los servicios…")
        onLayoutChanged: root.win.setPref("widthsServices", widths)
        onMenuRequested: (row, item, x, y) => {
            const s = row.data;
            const on = s.e === "active";
            ctx.popup(item, x, y, [
                { text: L10n.t("Iniciar"), enabled: !on, run: () => root.act(s, "start") },
                { text: L10n.t("Detener"), enabled: on, run: () => root.act(s, "stop") },
                { text: L10n.t("Reiniciar"), enabled: on, run: () => root.act(s, "restart") },
                { separator: true },
                { text: L10n.t("Iniciar con el equipo"), checked: s.f === "enabled", enabled: s.f === "enabled" || s.f === "disabled", run: () => root.act(s, s.f === "enabled" ? "disable" : "enable") },
                { separator: true },
                { text: L10n.t("Ver el registro"), run: () => root.win.openLog(s.id) },
                { text: L10n.t("Buscar en línea"), run: () => Acciones.searchOnline(`${s.id}.service`) },
                { text: L10n.t("Ir a detalles"), enabled: s.pid > 0, run: () => root.win.goDetails(s.pid) }
            ]);
        }
        columns: [
            { id: "name", title: L10n.t("Nombre"), text: r => r.data.id },
            { id: "pid", title: "PID", width: 76, right: true, text: r => r.data.pid ? String(r.data.pid) : "" },
            { id: "desc", title: L10n.t("Descripción"), width: 320, text: r => r.data.d },
            { id: "status", title: L10n.t("Estado"), width: 120, text: r => root.state(r.data) },
            { id: "start", title: L10n.t("Tipo de inicio"), width: 120, dim: true, text: r => root.startType(r.data.f) },
            { id: "group", title: L10n.t("Grupo"), width: 90, dim: true, text: r => r.data.a === "usuario" ? L10n.t("Usuario") : L10n.t("Sistema") }
        ]
    }

    ContextMenu {
        id: ctx

        onClosed: table.forceActiveFocus()
    }
}
