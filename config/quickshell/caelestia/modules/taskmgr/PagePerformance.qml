pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Pagina {
    id: root

    required property var win
    readonly property var s: Medidor.sample
    readonly property var info: Medidor.info
    property string current: win.prefs.resource ?? "cpu"
    readonly property bool graphs: win.prefs.miniGraphs !== false

    // Un color por recurso, como en Windows
    readonly property color cpuColour: Fluent.light ? "#1178ad" : "#4cb4e7"
    readonly property color memColour: Fluent.light ? "#7a3db8" : "#a887e0"
    readonly property color diskColour: Fluent.light ? "#4d8b0c" : "#79c05a"
    readonly property color netColour: Fluent.light ? "#a74f01" : "#d9945a"
    readonly property color gpuColour: Fluent.light ? "#1d62c4" : "#6f9cf0"

    readonly property var resources: {
        if (!s || !info)
            return [];
        const out = [
            { id: "cpu", kind: "cpu", title: "CPU", sub: `${L10n.num(s.cpu.uso, 0)}% ${L10n.num(s.cpu.ghz, 2)} GHz`, values: Medidor.cpu, max: 100, colour: cpuColour },
            { id: "mem", kind: "mem", title: L10n.t("Memoria"), sub: `${gb(s.mem.uso)}/${gb(s.mem.total)} GB (${L10n.num(100 * s.mem.uso / s.mem.total, 0)}%)`, values: Medidor.mem, max: 100, colour: memColour }
        ];
        info.discos.forEach((d, i) => {
            const v = s.discos[d.id];
            if (v)
                out.push({ id: `d:${d.id}`, kind: "disk", disk: d, title: `${L10n.t("Disco")} ${i} (${d.montajes[0] ?? d.id})`, sub: `${d.usb ? "USB" : d.tipo}`, sub2: `${L10n.num(v.act, 0)}%`, values: Medidor.disks[d.id]?.act ?? [], max: 100, colour: diskColour });
        });
        for (const id in s.red) {
            const n = s.red[id];
            if (!n.on && !n.rx)
                continue;
            const h = Medidor.nets[id];
            out.push({ id: `n:${id}`, kind: "net", net: id, title: n.wifi ? "Wi-Fi" : n.virtual ? id : L10n.t("Ethernet"), sub: id, sub2: `${L10n.t("E:")} ${short(n.sube)} ${L10n.t("R:")} ${short(n.baja)} Kbps`, values: h?.baja ?? [], values2: h?.sube, max: ceilRate(Math.max(...(h?.baja ?? [0]), ...(h?.sube ?? [0]))), colour: netColour });
        }
        info.gpus.forEach((g, i) => {
            const v = s.gpus[g.id];
            if (v)
                out.push({ id: `g:${g.id}`, kind: "gpu", gpu: g, title: `GPU ${i}`, sub: g.nombre, sub2: `${L10n.num(v.uso, 0)}%${v.temp ? ` (${v.temp} °C)` : ""}`, values: Medidor.gpus[g.id]?.uso ?? [], max: 100, colour: gpuColour });
        });
        return out;
    }
    readonly property var res: resources.find(r => r.id === current) ?? resources[0] ?? null
    readonly property string kind: res?.kind ?? ""

    function gb(b: real): string {
        return L10n.num(b / 1073741824, 1);
    }

    function short(bits: real): string {
        return L10n.num(bits / 1000, 0);
    }

    // Tope de la gráfica de red: el siguiente escalón redondo
    function ceilRate(v: real): real {
        for (const k of [1e5, 5e5, 1e6, 5e6, 1e7, 5e7, 1e8, 5e8, 1e9, 2.5e9, 1e10])
            if (v <= k)
                return k;
        return v;
    }

    function ceilBytes(v: real): real {
        for (const k of [1e5, 1e6, 1e7, 5e7, 1e8, 5e8, 1e9, 5e9])
            if (v <= k)
                return k;
        return v;
    }

    function step(d: int): void {
        const i = resources.findIndex(r => r.id === res?.id);
        const n = resources[i + d];
        if (n)
            pick(n.id);
    }

    function pick(id: string): void {
        current = id;
        win.setPref("resource", id);
    }

    // Datos grandes y tabla de la derecha
    readonly property var big: {
        if (!res)
            return [];
        const m = s.mem;
        switch (res.kind) {
        case "cpu":
            return [[L10n.t("Uso"), Medidor.pct(s.cpu.uso, 0)], [L10n.t("Velocidad"), `${L10n.num(s.cpu.ghz, 2)} GHz`], null, [L10n.t("Procesos"), s.cpu.procs], [L10n.t("Subprocesos"), s.cpu.hilos], [L10n.t("Archivos abiertos"), s.cpu.fds], null, [L10n.t("Tiempo activo"), Medidor.clock(s.cpu.activo)]];
        case "mem":
            return [[L10n.t("En uso (comprimida)"), `${gb(m.uso)} GB (${m.zram > 1e8 ? `${gb(m.zram)} GB` : `${L10n.num(m.zram / 1048576, 0)} MB`})`], [L10n.t("Disponible"), `${gb(m.disp)} GB`], null, [L10n.t("Confirmada"), `${gb(m.conf)}/${gb(m.limite)} GB`], [L10n.t("En caché"), `${gb(m.cache)} GB`], null, [L10n.t("Intercambio"), `${gb(m.swapuso)}/${gb(m.swap)} GB`], [L10n.t("Kernel recuperable"), Medidor.bytes(m.pag)], [L10n.t("Kernel fija"), Medidor.bytes(m.nopag)]];
        case "disk": {
                const d = s.discos[res.disk.id];
                return [[L10n.t("Tiempo de actividad"), Medidor.pct(d.act, 0)], [L10n.t("Tiempo de respuesta promedio"), `${L10n.num(d.resp, 1)} ms`], null, [L10n.t("Velocidad de lectura"), `${Medidor.bytes(d.lee)}/s`], [L10n.t("Velocidad de escritura"), `${Medidor.bytes(d.esc)}/s`]];
            }
        case "net": {
                const n = s.red[res.net];
                return [[L10n.t("Enviar"), Medidor.bits(n.sube)], null, [L10n.t("Recibir"), Medidor.bits(n.baja)]];
            }
        case "gpu": {
                const g = s.gpus[res.gpu.id];
                const mb = v => `${gb(v)}`;
                const out = [[L10n.t("Uso"), Medidor.pct(g.uso, 0)], [L10n.t("Memoria de GPU"), `${mb(g.vram + g.gtt)}/${mb(res.gpu.vram + res.gpu.gtt)} GB`], null, [L10n.t("Memoria dedicada de GPU"), `${mb(g.vram)}/${mb(res.gpu.vram)} GB`], [L10n.t("Memoria compartida de GPU"), `${mb(g.gtt)}/${mb(res.gpu.gtt)} GB`]];
                if (g.temp)
                    out.push(null, [L10n.t("Temperatura de GPU"), `${g.temp} °C`]);
                if (g.vatios)
                    out.push([L10n.t("Consumo"), `${g.vatios} W`]);
                return out;
            }
        }
        return [];
    }
    readonly property var facts: {
        if (!res)
            return [];
        const c = info.cpu;
        const m = info.mem;
        const yes = v => v ? L10n.t("Sí") : L10n.t("No");
        const rows = {
            cpu: () => [[L10n.t("Velocidad de base:"), `${L10n.num(c.base, 2)} GHz`], ["Sockets:", c.sockets], [L10n.t("Núcleos:"), c.nucleos], [L10n.t("Procesadores lógicos:"), c.logicos], [L10n.t("Virtualización:"), c.virt ? L10n.t("Habilitada") : L10n.t("Deshabilitada")], [L10n.t("Caché L1:"), c.l1], [L10n.t("Caché L2:"), c.l2], [L10n.t("Caché L3:"), c.l3], [L10n.t("Temperatura:"), s.cpu.temp ? `${s.cpu.temp} °C` : ""]],
            mem: () => [[L10n.t("Velocidad:"), m.velocidad ? `${m.velocidad} MT/s` : ""], [L10n.t("Ranuras usadas:"), m.ranuras ? L10n.t("%1 de %2").arg(m.ranuras[0]).arg(m.ranuras[1]) : ""], [L10n.t("Factor de forma:"), m.formato], [L10n.t("Tipo:"), m.tipo], [L10n.t("Reservada para hardware:"), m.instalada ? `${L10n.num((m.instalada - s.mem.total) / 1048576, 0)} MB` : ""]],
            disk: () => [[L10n.t("Capacidad:"), Medidor.bytes(res.disk.cap, 0)], [L10n.t("Montado en:"), res.disk.montajes.join(", ") || "—"], [L10n.t("Disco del sistema:"), yes(res.disk.sistema)], [L10n.t("Intercambio:"), yes(res.disk.swap)], [L10n.t("Tipo:"), res.disk.tipo]],
            net: () => {
                const n = s.red[res.net];
                const nic = (win.nics ?? []).find(x => x.name === res.net);
                return [[L10n.t("Nombre del adaptador:"), res.net], [L10n.t("Tipo de conexión:"), res.title], [L10n.t("Velocidad de vínculo:"), n.vel ? Medidor.bits(n.vel * 1e6) : ""], [L10n.t("Dirección IPv4:"), (nic?.ip ?? []).find(i => i.includes("."))?.split("/")[0] ?? ""], [L10n.t("Dirección IPv6:"), (nic?.ip ?? []).find(i => i.includes(":"))?.split("/")[0] ?? ""], [L10n.t("Total recibido:"), Medidor.bytes(n.rx)], [L10n.t("Total enviado:"), Medidor.bytes(n.tx)]];
            },
            gpu: () => [[L10n.t("Controlador:"), res.gpu.driver], [L10n.t("Versión del kernel:"), info.kernel], [L10n.t("Ubicación física:"), `PCI ${res.gpu.ranura}`], [L10n.t("Frecuencia:"), s.gpus[res.gpu.id].mhz ? `${s.gpus[res.gpu.id].mhz} MHz` : ""]]
        }[res.kind]();
        return rows.filter(r => r[1] !== "" && r[1] !== undefined);
    }

    function copy(): void {
        const lines = [res.title, res.sub, "", ...big.filter(b => b).map(b => `${b[0]}\t${b[1]}`), "", ...facts.map(f => `${f[0]}\t${f[1]}`)];
        Quickshell.execDetached(["wl-copy", "--", lines.join("\n")]);
    }

    title: L10n.t("Rendimiento")
    tools: [
        Tool {
            icon: "add_task"
            text: L10n.t("Ejecutar nueva tarea")
            onClicked: root.win.newTask()
        },
        Tool {
            id: more

            icon: "more_horiz"
            text: ""
            spacing: 0
            onClicked: menu.popup(more, 0, more.height + 4, [
                { text: L10n.t("Copiar"), icon: "content_copy", hint: "Ctrl+C", run: () => root.copy() }
            ])
        }
    ]

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Down)
            step(1);
        else if (event.key === Qt.Key_Up)
            step(-1);
        else if (event.key === Qt.Key_C && event.modifiers & Qt.ControlModifier)
            copy();
        else
            return;
        event.accepted = true;
    }

    // --- Lista de recursos
    ListView {
        id: side

        x: 8
        y: 8
        width: Math.min(250, parent.width * 0.32)
        height: parent.height - 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: 2
        model: ScriptModel {
            objectProp: "id"
            values: root.resources
        }

        delegate: Rectangle {
            id: item

            required property var modelData
            readonly property bool active: root.res?.id === modelData.id

            width: side.width
            height: root.graphs ? 66 : 54
            radius: Fluent.radius
            color: active ? Fluent.hover : mouse.pressed ? Fluent.pressed : mouse.containsMouse ? Fluent.hover : "transparent"

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 20
                radius: 1.5
                visible: item.active
                color: Fluent.accent
            }

            Grafica {
                id: mini

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 66
                height: 46
                visible: root.graphs
                grid: false
                values: item.modelData.values
                values2: item.modelData.values2 ?? null
                max: item.modelData.max
                colour: item.modelData.colour
            }

            Rectangle {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.graphs
                width: 10
                height: 10
                radius: 5
                color: item.modelData.colour
            }

            Column {
                x: root.graphs ? 88 : 36
                width: parent.width - x - 8
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: item.modelData.title
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    text: item.modelData.sub
                    color: Fluent.text2
                    font: Fluent.font(12)
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    visible: !!item.modelData.sub2
                    text: item.modelData.sub2 ?? ""
                    color: Fluent.text2
                    font: Fluent.font(12)
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => {
                    if (event.button === Qt.LeftButton)
                        return root.pick(item.modelData.id);
                    menu.popup(item, event.x, event.y, [
                        { text: root.graphs ? L10n.t("Ocultar gráficos") : L10n.t("Mostrar gráficos"), run: () => root.win.setPref("miniGraphs", !root.graphs) },
                        { separator: true },
                        { text: L10n.t("Copiar"), hint: "Ctrl+C", run: () => root.copy() }
                    ]);
                }
            }
        }
    }

    // --- Detalle
    Flickable {
        id: detail

        anchors.left: side.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        contentHeight: Math.max(height, col.implicitHeight + 24)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: root.res !== null

        ColumnLayout {
            id: col

            width: parent.width
            height: Math.max(implicitHeight, detail.height - 16)
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 12

                StyledText {
                    text: root.res?.title ?? ""
                    font: Fluent.font(28)
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignBaseline
                    text: root.kind === "cpu" ? root.info.cpu.nombre : root.kind === "mem" ? `${root.gb(root.info.mem.instalada || root.s.mem.total)} GB ${root.info.mem.tipo ?? ""}` : root.kind === "disk" ? root.res.disk.modelo : root.kind === "gpu" ? root.res.gpu.nombre : root.res?.net ?? ""
                    horizontalAlignment: Text.AlignRight
                    font: Fluent.font(16)
                    elide: Text.ElideRight
                }
            }

            // Una gráfica (o una por procesador lógico, o por motor de la GPU)
            Loader {
                id: main

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 230
                sourceComponent: root.kind === "cpu" && root.win.prefs.perCore ? coresView : root.kind === "gpu" ? enginesView : single
            }

            // Memoria: composición. Disco: velocidad. GPU: memoria dedicada
            Loader {
                Layout.fillWidth: true
                Layout.topMargin: 6
                active: ["mem", "disk", "gpu"].includes(root.kind)
                visible: active
                sourceComponent: root.kind === "mem" ? composition : root.kind === "disk" ? transfer : vram
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 10
                Layout.bottomMargin: 8
                spacing: 22

                Column {
                    Layout.alignment: Qt.AlignTop
                    Layout.maximumWidth: detail.width * 0.62
                    spacing: 10

                    Repeater {
                        model: {
                            const lines = [[]];
                            for (const b of root.big)
                                b ? lines[lines.length - 1].push(b) : lines.push([]);
                            return lines;
                        }

                        Row {
                            id: line

                            required property var modelData

                            spacing: 20

                            Repeater {
                                model: line.modelData

                                Column {
                                    id: fact

                                    required property var modelData

                                    StyledText {
                                        text: fact.modelData[0]
                                        color: Fluent.text2
                                        font: Fluent.font(12)
                                    }
                                    StyledText {
                                        text: String(fact.modelData[1])
                                        font: Fluent.font(20)
                                    }
                                }
                            }
                        }
                    }
                }

                Grid {
                    Layout.alignment: Qt.AlignTop
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 3

                    Repeater {
                        model: [].concat(...root.facts.map(f => [{ t: f[0], dim: true }, { t: String(f[1]) }]))

                        StyledText {
                            required property var modelData

                            text: modelData.t
                            color: modelData.dim ? Fluent.text2 : Fluent.text
                            font: Fluent.font(12)
                        }
                    }
                }
            }
        }
    }

    component Caption: RowLayout {
        property string start
        property string end

        StyledText {
            Layout.fillWidth: true
            text: parent.start
            color: Fluent.text2
            font: Fluent.font(12)
        }
        StyledText {
            text: parent.end
            color: Fluent.text2
            font: Fluent.font(12)
        }
    }

    readonly property string span: L10n.t("%1 segundos").arg(Math.round((Medidor.speeds[Medidor.speed] || 1000) * Medidor.points / 1000))

    Component {
        id: single

        ColumnLayout {
            spacing: 2

            Caption {
                Layout.fillWidth: true
                start: ({ cpu: L10n.t("% de uso"), mem: L10n.t("Uso de memoria"), disk: L10n.t("Tiempo de actividad"), net: L10n.t("Rendimiento") })[root.kind] ?? ""
                end: root.kind === "net" ? Medidor.bits(root.res.max) : root.kind === "mem" ? `${root.gb(root.s.mem.total)} GB` : "100%"
            }

            Grafica {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: root.res?.values ?? []
                values2: root.kind === "cpu" && root.win.prefs.kernelTimes ? Medidor.kernel : root.res?.values2 ?? null
                max: root.res?.max ?? 100
                colour: root.res?.colour ?? Fluent.accent
                tick: Medidor.tick

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: event => root.graphMenu(this, event.x, event.y)
                }
            }

            Caption {
                Layout.fillWidth: true
                start: root.span
                end: "0"
            }
        }
    }

    function graphMenu(item: Item, x: real, y: real): void {
        const cpu = kind === "cpu";
        menu.popup(item, x, y, [
            ...(cpu ? [
                { text: L10n.t("Cambiar gráfico a"), sub: [
                        { text: L10n.t("Uso general"), radio: true, checked: !win.prefs.perCore, run: () => win.setPref("perCore", false) },
                        { text: L10n.t("Procesadores lógicos"), radio: true, checked: !!win.prefs.perCore, run: () => win.setPref("perCore", true) }
                    ] },
                { text: L10n.t("Mostrar tiempos del kernel"), checked: !!win.prefs.kernelTimes, enabled: !win.prefs.perCore, run: () => win.setPref("kernelTimes", !win.prefs.kernelTimes) },
                { separator: true }
            ] : []),
            { text: L10n.t("Copiar"), hint: "Ctrl+C", run: () => root.copy() }
        ]);
    }

    Component {
        id: coresView

        ColumnLayout {
            id: many

            readonly property int n: Medidor.cores.length
            readonly property int cols: Math.ceil(Math.sqrt(n * 1.6))

            spacing: 2

            Caption {
                Layout.fillWidth: true
                start: L10n.t("% de uso en %1").arg(root.span)
                end: "100%"
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: many.cols
                columnSpacing: 6
                rowSpacing: 6
                uniformCellWidths: true
                uniformCellHeights: true

                Repeater {
                    model: many.n

                    Grafica {
                        required property int index

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        values: Medidor.cores[index] ?? []
                        colour: root.cpuColour
                        columns: 5
                        rows: 5
                        tick: Medidor.tick

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            onClicked: event => root.graphMenu(this, event.x, event.y)
                        }
                    }
                }
            }
        }
    }

    // Cuatro motores a la vez; cada título elige cuál se ve
    Component {
        id: enginesView

        GridLayout {
            id: engines

            readonly property var hist: Medidor.gpus[root.res?.gpu?.id ?? ""]?.motores ?? ({})
            readonly property var names: Object.keys(hist)
            readonly property var slots: {
                const wanted = root.win.prefs.engines ?? [];
                const rest = ["gfx", "compute", "dec", "enc", ...names].filter((k, i, a) => names.includes(k) && a.indexOf(k) === i);
                return [0, 1, 2, 3].map(i => names.includes(wanted[i]) ? wanted[i] : rest[i]).filter(k => k);
            }

            columns: slots.length > 1 ? 2 : 1
            columnSpacing: 10
            rowSpacing: 6
            uniformCellWidths: true

            Repeater {
                model: engines.slots.length || 1

                ColumnLayout {
                    id: eng

                    required property int index
                    readonly property string engine: engines.slots[index] ?? ""

                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true

                        IconTextButton {
                            id: pickEngine

                            type: ButtonBase.Text
                            implicitHeight: 24
                            font: Fluent.font(12)
                            icon: "keyboard_arrow_down"
                            text: eng.engine ? Procesos.engine(eng.engine) : L10n.t("% de uso")
                            onClicked: menu.popup(pickEngine, 0, 26, engines.names.map(k => ({
                                            text: Procesos.engine(k),
                                            radio: true,
                                            checked: k === eng.engine,
                                            run: () => {
                                                const e = [...engines.slots];
                                                e[eng.index] = k;
                                                root.win.setPref("engines", e);
                                            }
                                        })))
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        StyledText {
                            text: Medidor.pct(eng.engine ? root.s?.gpus[root.res?.gpu?.id]?.motores[eng.engine] ?? 0 : root.s?.gpus[root.res?.gpu?.id]?.uso ?? 0, 0)
                            color: Fluent.text2
                            font: Fluent.font(12)
                        }
                    }

                    Grafica {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        values: eng.engine ? engines.hist[eng.engine] ?? [] : root.res?.values ?? []
                        colour: root.gpuColour
                        rows: 6
                        tick: Medidor.tick
                    }
                }
            }
        }
    }

    Component {
        id: transfer

        ColumnLayout {
            readonly property var h: Medidor.disks[root.res?.disk?.id ?? ""]

            spacing: 2

            Caption {
                Layout.fillWidth: true
                start: L10n.t("Velocidad de transferencia de disco")
                end: `${Medidor.bytes(small.max, 0)}/s`
            }
            Grafica {
                id: small

                Layout.fillWidth: true
                Layout.preferredHeight: 80
                values: parent.h?.lee ?? []
                values2: parent.h?.esc ?? null
                max: root.ceilBytes(Math.max(1, ...(parent.h?.lee ?? [0]), ...(parent.h?.esc ?? [0])))
                colour: root.diskColour
                rows: 4
                tick: Medidor.tick
            }
            Caption {
                Layout.fillWidth: true
                start: root.span
                end: "0"
            }
        }
    }

    Component {
        id: vram

        ColumnLayout {
            readonly property var h: Medidor.gpus[root.res?.gpu?.id ?? ""]

            spacing: 2
            visible: (root.res?.gpu?.vram ?? 0) > 0

            Caption {
                Layout.fillWidth: true
                start: L10n.t("Uso de memoria dedicada de GPU")
                end: `${root.gb(root.res?.gpu?.vram ?? 0)} GB`
            }
            Grafica {
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                values: parent.h?.vram ?? []
                max: root.res?.gpu?.vram ?? 1
                colour: root.gpuColour
                rows: 3
                tick: Medidor.tick
            }
        }
    }

    Component {
        id: composition

        ColumnLayout {
            id: comp

            readonly property var m: root.s?.mem ?? ({ total: 1, uso: 0, sucia: 0, cache: 0, libre: 0 })
            readonly property var parts: [
                { n: L10n.t("En uso"), v: m.uso, a: 0.28, d: L10n.t("Memoria que usan los programas y el sistema") },
                { n: L10n.t("Modificada"), v: m.sucia, a: 0.45, d: L10n.t("Datos que hay que escribir en el disco antes de reutilizar esta memoria") },
                { n: L10n.t("En espera"), v: Math.max(0, m.total - m.uso - m.sucia - m.libre), a: 0.1, d: L10n.t("Copias de archivos que no se están usando; se libera en cuanto haga falta") },
                { n: L10n.t("Libre"), v: m.libre, a: 0, d: L10n.t("Memoria que nadie está usando") }
            ]
            property int over: -1

            spacing: 2

            StyledText {
                text: comp.over < 0 ? L10n.t("Composición de memoria") : `${comp.parts[comp.over].n} (${Medidor.bytes(comp.parts[comp.over].v)}): ${comp.parts[comp.over].d}`
                color: Fluent.text2
                font: Fluent.font(12)
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Rectangle {
                id: strip

                Layout.fillWidth: true
                implicitHeight: 48
                color: Qt.alpha(root.memColour, 0.04)
                border.width: 1
                border.color: Qt.alpha(root.memColour, 0.75)

                Row {
                    anchors.fill: parent
                    anchors.margins: 1

                    Repeater {
                        model: comp.parts.length

                        Rectangle {
                            id: part

                            required property int index

                            width: (strip.width - 2) * comp.parts[index].v / comp.m.total
                            height: parent.height
                            color: Qt.alpha(root.memColour, comp.parts[index].a + (partMouse.containsMouse ? 0.12 : 0))

                            Rectangle {
                                anchors.right: parent.right
                                width: 1
                                height: parent.height
                                visible: part.index < 3
                                color: Qt.alpha(root.memColour, 0.75)
                            }
                            MouseArea {
                                id: partMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                onContainsMouseChanged: comp.over = containsMouse ? part.index : comp.over === part.index ? -1 : comp.over
                            }
                        }
                    }
                }
            }
        }
    }

    ContextMenu {
        id: menu

        onClosed: root.forceActiveFocus()
    }
}
