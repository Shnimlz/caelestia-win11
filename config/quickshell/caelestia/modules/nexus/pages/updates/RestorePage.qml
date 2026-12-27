pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Puntos de restauración: las instantáneas de snapper con las opciones de «Protección del sistema» de Windows.
// La lista solo la puede leer el administrador; se pide permiso una vez y dura mientras la página esté abierta.
PageBase {
    id: root

    readonly property string conf: configs[0]?.conf ?? "root"
    property var configs: []
    property var points: []
    property var settings: ({})
    property var kernels: []
    property int booted
    property bool loaded
    property string failure
    property string notice
    property string busy // orden en marcha
    property var picked: ({}) // n → true
    readonly property list<int> chosen: Object.keys(picked).filter(k => picked[k]).map(Number)
    property int limit: 25
    property string filter: "todo"

    // Cada actualización deja un punto antes y otro después: se enseñan juntos
    readonly property var groups: {
        const after = {};
        for (const p of points)
            if (p.tipo === "post" && p.previa)
                after[p.previa] = p;
        const seen = new Set(Object.values(after).map(p => p.n));
        return [...points].reverse().filter(p => !seen.has(p.n)).map(p => ({ p: p, post: after[p.n] ?? null, k: p.n }));
    }
    readonly property var shown: groups.filter(g => filter === "todo" || (filter === "mios" ? g.p.tipo === "single" : g.p.tipo !== "single"))

    function send(que: string, args = ({})): void {
        busy = que;
        failure = "";
        server.write(JSON.stringify(Object.assign({ que: que, conf: conf }, args)) + "\n");
    }

    function reason(code: string): string {
        return ({
                "en-uso": L10n.t("Ese punto está en uso y no se puede eliminar."),
                "pacman": L10n.t("Hay una instalación en marcha. Espera a que termine."),
                "arrancado": L10n.t("Ya estás dentro de un punto de restauración.")
            })[code] ?? code;
    }

    function answer(r: var): void {
        busy = "";
        if (!r.ok) {
            if (r.error === "kernel")
                boot.open = true;
            else
                failure = reason(r.error);
            compare.open = false;
            return;
        }
        switch (r.que) {
        case "configs":
            configs = r.datos;
            if (configs.length)
                send("listar");
            else
                loaded = true;
            return;
        case "listar":
            points = r.datos.puntos;
            kernels = r.datos.kernels;
            booted = r.datos.arrancado;
            settings = r.datos.ajustes;
            picked = {};
            loaded = true;
            return;
        case "cambios":
            compare.data = r.datos;
            return;
        case "restaurar":
            done.previous = r.datos.previa;
            done.open = true;
            break;
        case "crear":
            notice = L10n.t("Punto de restauración creado");
            break;
        case "borrar":
            notice = L10n.t("Puntos eliminados");
            break;
        }
        send("listar");
    }

    title: L10n.t("Puntos de restauración")

    Process {
        id: server

        command: ["pkexec", "--disable-internal-agent", Quickshell.shellPath("modules/nexus/instantaneas.py")]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.answer(JSON.parse(line));
                } catch (e) {
                    console.warn("Puntos de restauración:", e);
                }
            }
        }
        onStarted: root.send("configs")
        onExited: code => {
            root.busy = "";
            root.loaded = false;
            if (code === 126 || code === 127)
                root.failure = L10n.t("Hace falta la contraseña de un administrador para ver los puntos.");
        }
    }

    ContentDialog {
        id: create

        property string text
        property bool keep

        title: L10n.t("Crear un punto de restauración")
        message: L10n.t("Escribe algo que te ayude a reconocerlo. La fecha y la hora se añaden solas.")
        acceptLabel: L10n.t("Crear")
        acceptAllowed: text.trim() !== ""
        onOpenChanged: {
            if (open) {
                text = "";
                keep = false;
            }
        }
        onAccepted: root.send("crear", { descripcion: text.trim(), conservar: keep })
        content: ColumnLayout {
            spacing: 8

            StyledTextField {
                Layout.fillWidth: true
                placeholderText: L10n.t("Descripción")
                onTextChanged: create.text = text
                Component.onCompleted: forceActiveFocus()
            }
            ToggleRow {
                text: L10n.t("Conservar siempre")
                subtext: L10n.t("La limpieza automática no lo eliminará")
                checked: create.keep
                onToggled: create.keep = checked
            }
        }
    }

    ContentDialog {
        id: edit

        property var point: ({})
        property string text
        property bool keep

        title: L10n.t("Editar el punto %1").arg(point.n ?? "")
        acceptLabel: L10n.t("Guardar")
        onAccepted: root.send("modificar", { n: point.n, descripcion: text.trim(), conservar: keep })
        content: ColumnLayout {
            spacing: 8

            StyledTextField {
                Layout.fillWidth: true
                placeholderText: L10n.t("Descripción")
                text: edit.point.descripcion ?? ""
                onTextChanged: edit.text = text
            }
            ToggleRow {
                text: L10n.t("Conservar siempre")
                subtext: L10n.t("La limpieza automática no lo eliminará")
                checked: edit.keep
                onToggled: edit.keep = checked
            }
        }
    }

    ContentDialog {
        id: remove

        property var list: []

        title: list.length === 1 ? L10n.t("¿Eliminar el punto %1?").arg(list[0]) : L10n.t("¿Eliminar %1 puntos?").arg(list.length)
        message: L10n.t("No podrás volver a ese estado. Tus archivos y programas de ahora no cambian.")
        acceptLabel: L10n.t("Eliminar")
        accentCancel: true
        onAccepted: root.send("borrar", { ns: list })
    }

    // «Detectar programas afectados» y la confirmación, en un mismo cuadro
    ContentDialog {
        id: compare

        property var point: ({})
        property var data: null
        property bool restore

        title: restore ? L10n.t("¿Restaurar el sistema al punto %1?").arg(point.n ?? "") : L10n.t("Programas afectados")
        message: (restore ? L10n.t("Vuelven los programas y la configuración del sistema de %1. Tus documentos y tu carpeta personal no se tocan. Antes se crea otro punto, para poder deshacerlo.").arg(point.fecha ? Medidas.dateTime(new Date(point.fecha.replace(" ", "T"))) : "") : "")
        dialogWidth: 560
        contentHeight: data?.paquetes.length ? 260 : 60
        acceptLabel: restore ? L10n.t("Restaurar") : ""
        cancelLabel: restore ? L10n.t("Cancelar") : L10n.t("Cerrar")
        acceptAllowed: data !== null
        accentCancel: restore
        onAccepted: root.send("restaurar", { n: point.n })
        content: Item {
            LoadingIndicator {
                anchors.centerIn: parent
                visible: compare.data === null
                implicitSize: 32
            }
            StyledText {
                id: sum

                width: parent.width
                visible: compare.data !== null
                text: !compare.data ? "" : compare.data.paquetes.length === 0 ? L10n.t("No cambia ningún programa. Archivos del sistema distintos: %1.").arg(compare.data.archivos) : L10n.t("Programas que cambian: %1. Archivos del sistema distintos: %2.").arg(compare.data.paquetes.length).arg(compare.data.archivos)
                color: Fluent.text2
                wrapMode: Text.WordWrap
            }
            ListView {
                anchors.fill: parent
                anchors.topMargin: sum.height + 10
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: compare.data?.paquetes ?? []
                delegate: Item {
                    id: change

                    required property var modelData

                    width: ListView.view?.width ?? 0
                    height: 30

                    StyledText {
                        width: parent.width * 0.42
                        anchors.verticalCenter: parent.verticalCenter
                        text: change.modelData.name
                        elide: Text.ElideRight
                    }
                    StyledText {
                        x: parent.width * 0.44
                        width: parent.width * 0.56
                        anchors.verticalCenter: parent.verticalCenter
                        text: !change.modelData.despues ? L10n.t("se quitará") : !change.modelData.ahora ? L10n.t("volverá: %1").arg(change.modelData.despues) : `${change.modelData.ahora}  →  ${change.modelData.despues}`
                        color: !change.modelData.despues ? Fluent.critical : Fluent.text2
                        font: Fluent.font(12)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    ContentDialog {
        id: boot

        title: L10n.t("Este punto usa otro kernel")
        message: L10n.t("Con el equipo encendido no se puede restaurar sin riesgo de que no arranque. Se hace desde el menú de arranque:\n\n1. Reinicia y, en Limine, abre «Snapshots».\n2. Elige el punto %1 y espera a entrar.\n3. Pulsa «Restore now» en el aviso que aparece.").arg(compare.point.n ?? "")
        acceptLabel: L10n.t("Reiniciar ahora")
        accentCancel: true
        onAccepted: Quickshell.execDetached(["systemctl", "reboot"])
    }

    ContentDialog {
        id: done

        property int previous

        title: L10n.t("Sistema restaurado")
        message: L10n.t("Reinicia para que todos los programas usen lo restaurado. Si no era lo que querías, restaura el punto %1, que guarda cómo estaba justo antes.").arg(previous)
        acceptLabel: L10n.t("Reiniciar ahora")
        cancelLabel: L10n.t("Más tarde")
        onAccepted: Quickshell.execDetached(["systemctl", "reboot"])
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Guardan cómo estaban los programas y la configuración del sistema. Se crea uno antes y otro después de cada instalación. No son una copia de seguridad: están en el mismo disco y no incluyen tu carpeta personal.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.booted > 0
            severity: "warning"
            title: L10n.t("Has arrancado desde el punto %1").arg(root.booted)
            message: L10n.t("Lo que cambies ahora se perderá. Pulsa «Restore now» en el aviso de Limine para quedarte en él, o reinicia para volver.")
            action: L10n.t("Reiniciar ahora")
            onClicked: Quickshell.execDetached(["systemctl", "reboot"])
        }
        InfoBar {
            Layout.bottomMargin: 8
            visible: root.failure !== ""
            severity: "error"
            title: L10n.t("No se pudo terminar")
            message: root.failure
        }
        InfoBar {
            Layout.bottomMargin: 8
            visible: root.notice !== "" && root.failure === ""
            severity: "success"
            title: root.notice
            action: L10n.t("Entendido")
            onClicked: root.notice = ""
        }

        Card {
            visible: !root.loaded
            icon: "admin_panel_settings"
            label: server.running ? L10n.t("Esperando tu contraseña…") : L10n.t("Ver los puntos de restauración")
            subtext: L10n.t("Solo un administrador puede verlos. Se pide la contraseña una vez y vale mientras esta página siga abierta.")

            LoadingIndicator {
                visible: server.running
                implicitSize: 20
            }
            TextButton {
                visible: !server.running
                text: L10n.t("Continuar")
                onClicked: server.running = true
            }
        }
        InfoBar {
            visible: root.loaded && root.configs.length === 0
            severity: "warning"
            title: L10n.t("La protección del sistema está desactivada")
            message: L10n.t("Hace falta que el disco use Btrfs y tener instalado cachyos-snapper-support.")
        }

        Card {
            visible: root.loaded && root.configs.length > 0
            icon: "add_circle"
            label: L10n.t("Crear un punto de restauración")
            subtext: L10n.n(root.points.length, "Hay %1 punto guardado", "Hay %1 puntos guardados")

            LoadingIndicator {
                visible: root.busy !== ""
                implicitSize: 20
            }
            TextButton {
                disabled: root.busy !== ""
                text: L10n.t("Crear")
                onClicked: create.open = true
            }
        }

        Expander {
            visible: root.loaded && root.configs.length > 0
            icon: "tune"
            label: L10n.t("Configurar")
            subtext: L10n.t("Cuántos se guardan y cuándo se crean")

            ToggleRow {
                inner: true
                text: L10n.t("Crear puntos cada hora")
                subtext: L10n.t("Además de los de cada instalación")
                checked: root.settings.TIMELINE_CREATE === "yes"
                onToggled: root.send("ajustar", { clave: "TIMELINE_CREATE", valor: checked ? "yes" : "no" })
            }
            ToggleRow {
                inner: true
                text: L10n.t("Limpieza automática")
                subtext: L10n.t("Elimina los más antiguos cuando se pasa del límite")
                checked: root.settings.NUMBER_CLEANUP === "yes"
                onToggled: root.send("ajustar", { clave: "NUMBER_CLEANUP", valor: checked ? "yes" : "no" })
            }
            Card {
                inner: true
                label: L10n.t("Puntos que se guardan como máximo")

                ChoiceBox {
                    options: ["10", "20", "30", "50", "100"].map(v => ({ text: v, value: v }))
                    current: (root.settings.NUMBER_LIMIT ?? "50").split("-").pop()
                    onChosen: v => root.send("ajustar", { clave: "NUMBER_LIMIT", valor: `2-${v}` })
                }
            }
            Card {
                inner: true
                label: L10n.t("Espacio de disco que pueden ocupar")
                subtext: L10n.t("Al pasarlo, la limpieza elimina los más antiguos")

                ChoiceBox {
                    options: [["0.1", "10 %"], ["0.2", "20 %"], ["0.3", "30 %"], ["0.5", "50 %"]].map(v => ({ text: v[1], value: v[0] }))
                    current: root.settings.SPACE_LIMIT ?? "0.5"
                    onChosen: v => root.send("ajustar", { clave: "SPACE_LIMIT", valor: v })
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 16
            Layout.bottomMargin: 6
            visible: root.points.length > 0

            StyledText {
                Layout.fillWidth: true
                text: L10n.t("Puntos guardados")
                font: Fluent.font(14, Font.DemiBold)
            }
            TextButton {
                visible: root.chosen.length > 0
                type: TextButton.Tonal
                disabled: root.busy !== ""
                text: L10n.t("Eliminar seleccionados (%1)").arg(root.chosen.length)
                onClicked: {
                    remove.list = root.chosen;
                    remove.open = true;
                }
            }
            ChoiceBox {
                options: [{ text: L10n.t("Todos"), value: "todo" }, { text: L10n.t("De instalaciones"), value: "paquetes" }, { text: L10n.t("Manuales y por hora"), value: "mios" }]
                current: root.filter
                onChosen: v => root.filter = v
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "k"
                values: root.shown.slice(0, root.limit)
            }

            Expander {
                id: group

                required property var modelData
                readonly property var p: modelData.p

                icon: p.conservar ? "lock" : p.importante ? "star" : p.tipo === "single" ? "bookmark" : "deployed_code_history"
                label: p.descripcion || L10n.t("Sin descripción")
                subtext: [Medidas.dateTime(new Date(p.fecha.replace(" ", "T"))), p.tipo === "single" ? L10n.t("Manual") : L10n.t("Instalación"), p.kernels.length && p.kernels.join() !== root.kernels.join() ? L10n.t("otro kernel") : "", p.n === root.booted ? L10n.t("en uso") : ""].filter(x => x).join("  •  ")

                PointRow {
                    point: group.p
                    label: group.modelData.post ? L10n.t("Antes (punto %1)").arg(group.p.n) : L10n.t("Punto %1").arg(group.p.n)
                }
                PointRow {
                    visible: group.modelData.post !== null
                    point: group.modelData.post ?? group.p
                    label: L10n.t("Después (punto %1)").arg(group.modelData.post?.n ?? "")
                }
            }
        }

        TextButton {
            Layout.topMargin: 8
            visible: root.shown.length > root.limit
            type: TextButton.Tonal
            text: L10n.t("Mostrar más (%1)").arg(root.shown.length - root.limit)
            onClicked: root.limit += 40
        }
    }

    component PointRow: Card {
        id: row

        property var point

        inner: true
        subtext: [point.ocupa ? L10n.t("%1 propios").arg(Medidas.bytes(point.ocupa)) : "", point.conservar ? L10n.t("se conserva siempre") : ""].filter(x => x).join("  •  ")

        IconButton {
            icon: root.picked[row.point.n] ? "check_box" : "check_box_outline_blank"
            type: IconButton.Text
            disabled: row.point.enUso
            onClicked: root.picked = Object.assign({}, root.picked, { [row.point.n]: !root.picked[row.point.n] })
        }
        IconButton {
            icon: "edit"
            type: IconButton.Text
            disabled: root.busy !== ""
            onClicked: {
                edit.point = row.point;
                edit.keep = row.point.conservar;
                edit.open = true;
            }
        }
        TextButton {
            type: TextButton.Tonal
            disabled: root.busy !== ""
            text: L10n.t("Ver cambios")
            onClicked: row.look(false)
        }
        TextButton {
            disabled: root.busy !== "" || root.booted > 0
            text: L10n.t("Restaurar")
            onClicked: row.look(true)
        }

        function look(restore: bool): void {
            compare.point = point;
            compare.data = null;
            compare.restore = restore;
            compare.open = true;
            root.send("cambios", { n: point.n });
        }
    }
}
