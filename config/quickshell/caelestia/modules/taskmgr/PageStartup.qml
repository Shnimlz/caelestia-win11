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
    readonly property var target: table.selectedRow?.data ?? null
    readonly property var rows: {
        const q = query.toLowerCase();
        const sign = table.descending ? -1 : 1;
        const val = { name: x => x.name.toLowerCase(), status: x => x.on ? "a" : "b", source: x => x.mio ? "a" : "b", cmd: x => x.exec }[table.sortBy];
        return (data.value?.lista ?? []).filter(e => !e.solo || e.solo.includes("Hyprland")).filter(x => !q || `${x.name} ${x.exec}`.toLowerCase().includes(q)).sort((a, b) => sign * val(a).localeCompare(val(b))).map(x => ({ key: x.id, icon: Quickshell.iconPath(x.icon || "application-x-executable", "application-x-executable"), data: x }));
    }
    readonly property string bios: boot.value?.firmware ? L10n.t("Última hora de inicio del BIOS: %1 segundos").arg(L10n.num(boot.value.firmware, 1)) : ""

    title: L10n.t("Aplicaciones de arranque")
    tools: [
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: 12
            text: root.bios
            color: Fluent.text2
            font: Fluent.font(12)
        },
        Tool {
            icon: "check"
            text: L10n.t("Habilitar")
            disabled: !root.target || root.target.on
            onClicked: Acciones.startup(root.target, true)
        },
        Tool {
            icon: "block"
            text: L10n.t("Deshabilitar")
            disabled: !root.target || !root.target.on
            onClicked: Acciones.startup(root.target, false)
        }
    ]

    Datos {
        id: data

        cmd: "arranque"
    }
    Datos {
        id: boot

        script: "modules/taskmgr/datos.sh"
        cmd: "inicio"
    }

    Connections {
        function onChanged(): void {
            data.reload();
        }

        target: Acciones
    }

    InfoBar {
        id: note

        x: 12
        y: visible ? 10 : 0
        width: parent.width - 24
        height: visible ? implicitHeight : 0
        visible: data.value !== null && !data.value.activo
        severity: "warning"
        title: L10n.t("Tu sesión no ejecuta esta lista")
        message: L10n.t("Hyprland no abre los programas de «autostart» por su cuenta. Lo que se abre al entrar está en ~/.config/caelestia/hypr-user.lua.")
    }

    Tabla {
        id: table

        anchors.fill: parent
        anchors.topMargin: note.visible ? note.height + 20 : 0
        focus: true
        rows: root.rows
        empty: data.value ? L10n.t("No hay aplicaciones de arranque") : ""
        onActivated: row => Acciones.startup(row.data, !row.data.on)
        onMenuRequested: (row, item, x, y) => ctx.popup(item, x, y, [
                { text: row.data.on ? L10n.t("Deshabilitar") : L10n.t("Habilitar"), run: () => Acciones.startup(row.data, !row.data.on) },
                { separator: true },
                { text: L10n.t("Abrir la ubicación del archivo"), run: () => Acciones.openLocation(row.data.file) },
                { text: L10n.t("Buscar en línea"), run: () => Acciones.searchOnline(row.data.name) }
            ])
        columns: [
            { id: "name", title: L10n.t("Nombre"), text: r => r.data.name || r.data.id },
            { id: "status", title: L10n.t("Estado"), width: 130, text: r => r.data.on ? L10n.t("Habilitado") : L10n.t("Deshabilitado") },
            { id: "source", title: L10n.t("Origen"), width: 110, dim: true, text: r => r.data.mio ? L10n.t("Usuario") : L10n.t("Sistema") },
            { id: "cmd", title: L10n.t("Línea de comandos"), width: 360, dim: true, text: r => r.data.exec }
        ]
    }

    ContextMenu {
        id: ctx

        onClosed: table.forceActiveFocus()
    }
}
